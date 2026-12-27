import 'package:drift/drift.dart';

import '../../storage/vault_layout.dart';
import '../../utils/id_generator.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/pages_table.dart';
import '../tables/tags_table.dart';
import 'documents_helpers.dart';
import 'documents_query_helper.dart';
import 'tags_dao_helper.dart';

part 'documents_dao.g.dart';

/// Transactional data access for active documents, scoped titles & sorting.
@DriftAccessor(tables: <Type>[Documents, Pages, DocumentTags])
class DocumentsDao extends DatabaseAccessor<AppDatabase>
    with _$DocumentsDaoMixin {
  DocumentsDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
    IdGenerator? idGenerator,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs,
       _idGenerator = idGenerator ?? attachedDatabase.idGenerator;

  final ClockMs _clockMs;
  final IdGenerator _idGenerator;

  /// Inserts a document row together with all initial [pages] in one transaction.
  Future<DbWriteResult<DocumentRow>> createWithPages({
    String? id,
    required String title,
    String? folderId,
    List<NewPageInput> pages = const <NewPageInput>[],
    bool isFavorite = false,
    bool isLocked = false,
    List<String> unionTagSourceDocIds = const <String>[],
    int maxTagsPerDocument = 10,
    int? nowMs,
  }) async {
    if (id != null && !VaultLayout.isValidHexId(id)) {
      return const DbWriteResult.invalidInput('Invalid document id');
    }
    for (final NewPageInput p in pages) {
      assertValidPageRelPaths(
        originalRelPath: p.originalRelPath,
        processedRelPath: p.processedRelPath,
        thumbRelPath: p.thumbRelPath,
      );
    }
    final String trimmed = title.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a document title');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Document title too long');
    }
    final String key = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();
    final int totalSize = pages.fold<int>(
      0,
      (int sum, NewPageInput p) => sum + p.sizeBytes,
    );

    return transaction<DbWriteResult<DocumentRow>>(() async {
      final DocumentRow? clash = await _findActiveByScopeKey(folderId, key);
      if (clash != null) {
        return const DbWriteResult.duplicateName();
      }
      final String docId = id ?? _idGenerator.nextId();
      await into(documents).insert(
        DocumentsCompanion.insert(
          id: docId,
          title: trimmed,
          titleKey: key,
          folderId: Value<String?>(folderId),
          pageCount: Value<int>(pages.length),
          sizeBytes: Value<int>(totalSize),
          isFavorite: Value<bool>(isFavorite),
          isLocked: Value<bool>(isLocked),
          createdAtMs: ts,
          modifiedAtMs: ts,
        ),
      );
      if (pages.isNotEmpty) {
        await batch((Batch b) {
          b.insertAll(
            this.pages,
            <PagesCompanion>[
              for (int i = 0; i < pages.length; i++)
                PagesCompanion.insert(
                  id: _idGenerator.nextId(),
                  documentId: docId,
                  pageIndex: i,
                  originalRelPath: pages[i].originalRelPath,
                  processedRelPath: Value<String?>(pages[i].processedRelPath),
                  thumbRelPath: Value<String?>(pages[i].thumbRelPath),
                  widthPx: pages[i].widthPx,
                  heightPx: pages[i].heightPx,
                  sizeBytes: pages[i].sizeBytes,
                  rotationQuarterTurns: Value<int>(
                    pages[i].rotationQuarterTurns,
                  ),
                  filterKey: Value<String>(pages[i].filterKey),
                  cropCorners: Value<String?>(pages[i].edits.cornersText),
                  cropShapeKey: Value<String?>(pages[i].edits.shapeKey),
                  contentDegrees: Value<double?>(pages[i].edits.degrees),
                  isFlipped: Value<bool>(pages[i].edits.isFlipped),
                  filterStrength: Value<double>(pages[i].edits.filterStrength),
                  createdAtMs: ts,
                ),
            ],
          );
        });
      }
      if (unionTagSourceDocIds.isNotEmpty) {
        await copyUnionTagsInTx(
          attachedDatabase,
          sourceDocIds: unionTagSourceDocIds,
          targetDocId: docId,
          maxTagsPerDocument: maxTagsPerDocument,
        );
      }
      final DocumentRow created = (await getById(docId))!;
      return DbWriteResult.ok(created);
    });
  }

  /// Queries active documents matching [query].
  Future<List<DocumentRow>> listActive([
    DocListQuery query = const DocListQuery(),
  ]) {
    return buildActiveDocumentsQuery(
      documents,
      documentTags,
      () => select(documents),
      () => selectOnly(documentTags),
      query,
    ).get();
  }

  /// Reactive stream tracking [listActive] for the given [query].
  Stream<List<DocumentRow>> watchActive([
    DocListQuery query = const DocListQuery(),
  ]) {
    return buildActiveDocumentsQuery(
      documents,
      documentTags,
      () => select(documents),
      () => selectOnly(documentTags),
      query,
    ).watch();
  }

  /// Runs [query] with its limit and also counts every matching row, so both
  /// describe the same moment.
  Future<(List<DocumentRow>, int)> listActiveWithCount(DocListQuery query) {
    return transaction(() async {
      final Expression<int> count = documents.id.count();
      final TypedResult counted =
          await (selectOnly(documents)
                ..addColumns(<Expression<Object>>[count])
                ..where(
                  activeDocumentsFilter(
                    documents,
                    documentTags,
                    () => selectOnly(documentTags),
                    query,
                  ),
                ))
              .getSingle();
      return (await listActive(query), counted.read(count) ?? 0);
    });
  }

  /// Emits when documents or their tags change.
  Stream<void> watchDocumentChanges() => attachedDatabase.tableUpdates(
    TableUpdateQuery.onAllTables(<TableInfo<Table, Object?>>[
      documents,
      documentTags,
    ]),
  );

  /// Fetches a document row by [documentId].
  Future<DocumentRow?> getById(String documentId) {
    return (select(
      documents,
    )..where((Documents t) => t.id.equals(documentId))).getSingleOrNull();
  }

  /// Counts active documents inside [folderFilter].
  Future<int> countActive({
    DocFolderFilter folderFilter = const DocFolderFilter.all(),
  }) async {
    final Expression<int> countCol = documents.id.count();
    final JoinedSelectStatement<HasResultSet, dynamic> q = selectOnly(documents)
      ..addColumns(<Expression<Object>>[countCol])
      ..where(
        switch (folderFilter) {
          AllFoldersFilter() => documents.deletedAtMs.isNull(),
          RootFolderFilter() =>
            documents.deletedAtMs.isNull() & documents.folderId.isNull(),
          SpecificFolderFilter(:final String folderId) =>
            documents.deletedAtMs.isNull() &
                documents.folderId.equals(folderId),
        },
      );
    final TypedResult row = await q.getSingle();
    return row.read(countCol) ?? 0;
  }

  /// Renames an active document inside its current folder scope.
  Future<DbWriteResult<DocumentRow>> rename(
    String documentId,
    String newTitle, {
    int? nowMs,
  }) async {
    final String trimmed = newTitle.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a document title');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Document title too long');
    }
    final String newKey = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<DocumentRow>>(() async {
      final DocumentRow? existing = await (select(documents)
            ..where(
              (Documents t) =>
                  t.id.equals(documentId) & t.deletedAtMs.isNull(),
            ))
          .getSingleOrNull();
      if (existing == null) return const DbWriteResult.notFound();

      if (newKey != existing.titleKey) {
        final DocumentRow? clash = await _findActiveByScopeKey(
          existing.folderId,
          newKey,
          excludeId: documentId,
        );
        if (clash != null) return const DbWriteResult.duplicateName();
      }
      await (update(documents)..where((Documents t) => t.id.equals(documentId)))
          .write(
            DocumentsCompanion(
              title: Value<String>(trimmed),
              titleKey: Value<String>(newKey),
              modifiedAtMs: Value<int>(ts),
            ),
          );
      return DbWriteResult.ok((await getById(documentId))!);
    });
  }

  /// Moves active [documentIds] into [targetFolderId] (`null` = root) in one
  /// transaction, skipping any doc whose `titleKey` clashes in the destination.
  Future<MoveDocumentsOutcome> move(
    List<String> documentIds,
    String? targetFolderId, {
    int? nowMs,
  }) async {
    if (documentIds.isEmpty) {
      return const MoveDocumentsOutcome(
        movedIds: <String>[],
        skippedClashIds: <String>[],
      );
    }
    final int ts = nowMs ?? _clockMs();
    return transaction<MoveDocumentsOutcome>(() async {
      final List<DocumentRow> sources = await (select(documents)
            ..where(
              (Documents t) =>
                  t.id.isIn(documentIds) & t.deletedAtMs.isNull(),
            ))
          .get();

      final List<DocumentRow> destDocs = await (select(documents)
            ..where(
              (Documents t) =>
                  folderScopePredicate(t, targetFolderId) &
                  t.deletedAtMs.isNull(),
            ))
          .get();
      final Set<String> occupiedKeys =
          destDocs.map((DocumentRow d) => d.titleKey).toSet();

      final List<String> movedIds = <String>[];
      final List<String> skippedClashIds = <String>[];
      for (final DocumentRow doc in sources) {
        if (doc.folderId == targetFolderId) {
          movedIds.add(doc.id);
          continue;
        }
        if (occupiedKeys.contains(doc.titleKey)) {
          skippedClashIds.add(doc.id);
          continue;
        }
        occupiedKeys.add(doc.titleKey);
        movedIds.add(doc.id);
      }

      if (movedIds.isNotEmpty) {
        await (update(documents)..where((Documents t) => t.id.isIn(movedIds)))
            .write(
              DocumentsCompanion(
                folderId: Value<String?>(targetFolderId),
                modifiedAtMs: Value<int>(ts),
              ),
            );
      }
      return MoveDocumentsOutcome(
        movedIds: movedIds,
        skippedClashIds: skippedClashIds,
      );
    });
  }

  /// Sets `isFavorite` across all active [documentIds] in a single update.
  Future<void> setFavourite(
    List<String> documentIds,
    bool value, {
    int? nowMs,
  }) async {
    if (documentIds.isEmpty) return;
    final int ts = nowMs ?? _clockMs();
    await (update(documents)
          ..where(
            (Documents t) => t.id.isIn(documentIds) & t.deletedAtMs.isNull(),
          ))
        .write(
          DocumentsCompanion(
            isFavorite: Value<bool>(value),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }

  /// Sets `isLocked` across all active [documentIds] in a single update.
  Future<void> setLocked(
    List<String> documentIds,
    bool value, {
    int? nowMs,
  }) async {
    if (documentIds.isEmpty) return;
    final int ts = nowMs ?? _clockMs();
    await (update(documents)
          ..where(
            (Documents t) => t.id.isIn(documentIds) & t.deletedAtMs.isNull(),
          ))
        .write(
          DocumentsCompanion(
            isLocked: Value<bool>(value),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }

  /// Records the last opened timestamp for [documentId].
  Future<void> markOpened(String documentId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    await (update(documents)..where((Documents t) => t.id.equals(documentId)))
        .write(DocumentsCompanion(lastOpenedAtMs: Value<int>(ts)));
  }

  /// Recomputes `pageCount` and `sizeBytes` from child [pages] rows.
  Future<void> updateCachedTotals(String documentId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    final Expression<int> cntExpr = pages.id.count();
    final Expression<int> sumExpr = pages.sizeBytes.sum();
    final TypedResult row = await (selectOnly(pages)
          ..addColumns(<Expression<Object>>[cntExpr, sumExpr])
          ..where(pages.documentId.equals(documentId)))
        .getSingle();

    await (update(documents)..where((Documents t) => t.id.equals(documentId)))
        .write(
          DocumentsCompanion(
            pageCount: Value<int>(row.read(cntExpr) ?? 0),
            sizeBytes: Value<int>(row.read(sumExpr) ?? 0),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }

  /// Step 1 of two-step safe duplication: reads [documentId], its ordered
  /// pages, and active sibling titles to compute a unique `" (copy)"` plan
  /// without performing any database writes.
  Future<DuplicatePlan?> planDuplicate(String documentId) async {
    final DocumentRow? source = await (select(documents)
          ..where(
            (Documents t) =>
                t.id.equals(documentId) & t.deletedAtMs.isNull(),
          ))
        .getSingleOrNull();
    if (source == null) return null;

    final List<DocumentRow> siblings = await (select(documents)
          ..where(
            (Documents t) =>
                folderScopePredicate(t, source.folderId) &
                t.deletedAtMs.isNull(),
          ))
        .get();
    final Set<String> usedKeys =
        siblings.map((DocumentRow d) => d.titleKey).toSet();

    final List<PageRow> sourcePages = await (select(pages)
          ..where((Pages t) => t.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(Pages)>[
            (Pages t) => OrderingTerm.asc(t.pageIndex),
          ]))
        .get();

    return DuplicatePlan(
      sourceDocId: source.id,
      copyTitle: pickUniqueCopyTitle(source.title, usedKeys),
      folderId: source.folderId,
      isFavorite: source.isFavorite,
      isLocked: source.isLocked,
      totalSizeBytes: source.sizeBytes,
      sourcePages: List<PageRow>.unmodifiable(sourcePages),
    );
  }

  /// Step 2 of two-step safe duplication: after the vault copies source files
  /// to [pageCopies], inserts the new document and page rows atomically.
  ///
  /// Refuses with a typed [DbWriteResult] (writing nothing) when paths are
  /// invalid, equal any source path, collide with another copied page path, or
  /// the title/source state changed concurrently.
  Future<DbWriteResult<DocumentRow>> commitDuplicate(
    DuplicatePlan plan,
    String newDocumentId,
    List<DuplicatePageCopy> pageCopies, {
    bool copyTags = true,
    int maxTagsPerDocument = 10,
    int? nowMs,
  }) async {
    if (!VaultLayout.isValidHexId(newDocumentId) ||
        newDocumentId == plan.sourceDocId) {
      return const DbWriteResult.invalidInput('Invalid target document id');
    }
    final List<PageRow> sourcePages = plan.sourcePages.cast<PageRow>();
    if (pageCopies.length != sourcePages.length) {
      return const DbWriteResult.invalidInput(
        'Page copies do not match source page count',
      );
    }

    final Set<String> sourcePaths = <String>{
      for (final PageRow p in sourcePages) ...<String>[
        p.originalRelPath,
        if (p.processedRelPath != null) p.processedRelPath!,
        if (p.thumbRelPath != null) p.thumbRelPath!,
      ],
    };
    final Set<String> seenNewPaths = <String>{};
    final Set<String> seenNewPageIds = <String>{};

    for (int i = 0; i < sourcePages.length; i++) {
      final PageRow src = sourcePages[i];
      final DuplicatePageCopy copy = pageCopies[i];
      if (copy.sourcePageId != src.id ||
          !VaultLayout.isValidHexId(copy.newPageId) ||
          !seenNewPageIds.add(copy.newPageId)) {
        return const DbWriteResult.invalidInput('Invalid page copy mapping');
      }
      if (!isValidPageRelPaths(
        originalRelPath: copy.originalRelPath,
        processedRelPath: copy.processedRelPath,
        thumbRelPath: copy.thumbRelPath,
      )) {
        return const DbWriteResult.invalidInput('Invalid vault page path');
      }
      final List<String> candidates = <String>[
        copy.originalRelPath,
        if (copy.processedRelPath != null) copy.processedRelPath!,
        if (copy.thumbRelPath != null) copy.thumbRelPath!,
      ];
      for (final String path in candidates) {
        if (sourcePaths.contains(path)) {
          return const DbWriteResult.invalidInput(
            'Copied page paths must differ from source paths',
          );
        }
        if (!seenNewPaths.add(path)) {
          return const DbWriteResult.invalidInput(
            'Two copied pages cannot share a vault path',
          );
        }
      }
    }

    final String key = normalizeNameKey(plan.copyTitle);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<DocumentRow>>(() async {
      final DocumentRow? sourceStillActive = await (select(documents)
            ..where(
              (Documents t) =>
                  t.id.equals(plan.sourceDocId) & t.deletedAtMs.isNull(),
            ))
          .getSingleOrNull();
      if (sourceStillActive == null) {
        return const DbWriteResult.notFound();
      }
      final DocumentRow? clash = await _findActiveByScopeKey(
        plan.folderId,
        key,
      );
      if (clash != null) {
        return const DbWriteResult.duplicateName();
      }
      if (await getById(newDocumentId) != null) {
        return const DbWriteResult.invalidInput('Duplicate document id');
      }

      await into(documents).insert(
        DocumentsCompanion.insert(
          id: newDocumentId,
          title: plan.copyTitle,
          titleKey: key,
          folderId: Value<String?>(plan.folderId),
          pageCount: Value<int>(sourcePages.length),
          sizeBytes: Value<int>(plan.totalSizeBytes),
          isFavorite: Value<bool>(plan.isFavorite),
          isLocked: Value<bool>(plan.isLocked),
          createdAtMs: ts,
          modifiedAtMs: ts,
        ),
      );

      if (sourcePages.isNotEmpty) {
        await batch((Batch b) {
          b.insertAll(
            pages,
            <PagesCompanion>[
              for (int i = 0; i < sourcePages.length; i++)
                PagesCompanion.insert(
                  id: pageCopies[i].newPageId,
                  documentId: newDocumentId,
                  pageIndex: sourcePages[i].pageIndex,
                  originalRelPath: pageCopies[i].originalRelPath,
                  processedRelPath: Value<String?>(
                    pageCopies[i].processedRelPath,
                  ),
                  thumbRelPath: Value<String?>(pageCopies[i].thumbRelPath),
                  widthPx: sourcePages[i].widthPx,
                  heightPx: sourcePages[i].heightPx,
                  sizeBytes: sourcePages[i].sizeBytes,
                  rotationQuarterTurns: Value<int>(
                    sourcePages[i].rotationQuarterTurns,
                  ),
                  filterKey: Value<String>(sourcePages[i].filterKey),
                  cropCorners: Value<String?>(sourcePages[i].cropCorners),
                  cropShapeKey: Value<String?>(sourcePages[i].cropShapeKey),
                  contentDegrees: Value<double?>(sourcePages[i].contentDegrees),
                  isFlipped: Value<bool>(sourcePages[i].isFlipped),
                  filterStrength: Value<double>(sourcePages[i].filterStrength),
                  createdAtMs: ts,
                ),
            ],
          );
        });
      }

      if (copyTags) {
        await copyUnionTagsInTx(
          attachedDatabase,
          sourceDocIds: <String>[plan.sourceDocId],
          targetDocId: newDocumentId,
          maxTagsPerDocument: maxTagsPerDocument,
        );
      }

      return DbWriteResult.ok((await getById(newDocumentId))!);
    });
  }

  /// Returns active recently opened documents, falling back to modification time.
  Future<List<DocumentRow>> recent(int limit) {
    return (select(documents)
          ..where((Documents t) => t.deletedAtMs.isNull())
          ..orderBy(<OrderingTerm Function(Documents)>[
            (Documents t) => OrderingTerm(
              expression: t.lastOpenedAtMs,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            (Documents t) => OrderingTerm.desc(t.modifiedAtMs),
            (Documents t) => OrderingTerm.asc(t.id),
          ])
          ..limit(limit))
        .get();
  }

  /// Total byte size across all active (`deletedAtMs IS NULL`) documents.
  Future<int> totalActiveSizeBytes() async {
    final Expression<int> sumExpr = documents.sizeBytes.sum();
    final TypedResult row = await (selectOnly(documents)
          ..addColumns(<Expression<Object>>[sumExpr])
          ..where(documents.deletedAtMs.isNull()))
        .getSingle();
    return row.read(sumExpr) ?? 0;
  }

  /// Reactive stream of active document total byte size.
  Stream<int> watchTotalActiveSizeBytes() {
    final Expression<int> sumExpr = documents.sizeBytes.sum();
    return (selectOnly(documents)
          ..addColumns(<Expression<Object>>[sumExpr])
          ..where(documents.deletedAtMs.isNull()))
        .watchSingle()
        .map((TypedResult row) => row.read(sumExpr) ?? 0);
  }

  /// Total byte size across all trashed (`deletedAtMs IS NOT NULL`) documents.
  Future<int> totalTrashedSizeBytes() async {
    final Expression<int> sumExpr = documents.sizeBytes.sum();
    final TypedResult row = await (selectOnly(documents)
          ..addColumns(<Expression<Object>>[sumExpr])
          ..where(documents.deletedAtMs.isNotNull()))
        .getSingle();
    return row.read(sumExpr) ?? 0;
  }

  /// Reactive stream of trashed document total byte size.
  Stream<int> watchTotalTrashedSizeBytes() {
    final Expression<int> sumExpr = documents.sizeBytes.sum();
    return (selectOnly(documents)
          ..addColumns(<Expression<Object>>[sumExpr])
          ..where(documents.deletedAtMs.isNotNull()))
        .watchSingle()
        .map((TypedResult row) => row.read(sumExpr) ?? 0);
  }

  /// Hard-deletes dev/test-seeded documents whose ID starts with an 8-char
  /// lowercase hex [hexPrefix], returning all page vault relative paths so the
  /// dev sweeper can unlink their files afterward.
  Future<({List<String> docIds, List<String> pageRelPaths})>
  collectPathsAndDeleteByPrefix(String hexPrefix) async {
    if (!RegExp(r'^[0-9a-f]{8}$').hasMatch(hexPrefix)) {
      throw ArgumentError.value(
        hexPrefix,
        'hexPrefix',
        'Must be an 8-char lowercase hex prefix',
      );
    }
    return transaction<({List<String> docIds, List<String> pageRelPaths})>(
      () async {
        final List<DocumentRow> seeded = await (select(
          documents,
        )..where((Documents t) => t.id.like('$hexPrefix%'))).get();
        if (seeded.isEmpty) {
          return (docIds: const <String>[], pageRelPaths: const <String>[]);
        }
        final List<String> docIds =
            seeded.map((DocumentRow d) => d.id).toList();
        final List<PageRow> pageRows = await (select(
          pages,
        )..where((Pages t) => t.documentId.isIn(docIds))).get();
        final List<String> relPaths = <String>[
          for (final PageRow p in pageRows) ...<String>[
            p.originalRelPath,
            if (p.processedRelPath != null) p.processedRelPath!,
            if (p.thumbRelPath != null) p.thumbRelPath!,
          ],
        ];
        await (delete(
          documents,
        )..where((Documents t) => t.id.isIn(docIds))).go();
        return (docIds: docIds, pageRelPaths: relPaths);
      },
    );
  }

  Future<DocumentRow?> _findActiveByScopeKey(
    String? folderId,
    String key, {
    String? excludeId,
  }) {
    return (select(documents)
          ..where((Documents t) {
            Expression<bool> pred =
                folderScopePredicate(t, folderId) &
                t.deletedAtMs.isNull() &
                t.titleKey.equals(key);
            if (excludeId != null) {
              pred = pred & t.id.equals(excludeId).not();
            }
            return pred;
          })
          ..limit(1))
        .getSingleOrNull();
  }
}
