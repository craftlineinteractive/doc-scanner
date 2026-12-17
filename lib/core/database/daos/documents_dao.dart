import 'package:drift/drift.dart';

import '../../utils/id_generator.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/pages_table.dart';
import '../tables/tags_table.dart';
import 'documents_helpers.dart';
import 'documents_query_helper.dart';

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
    required String title,
    String? folderId,
    List<NewPageInput> pages = const <NewPageInput>[],
    bool isFavorite = false,
    bool isLocked = false,
    int? nowMs,
  }) async {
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
      final String docId = _idGenerator.nextId();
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
                  createdAtMs: ts,
                ),
            ],
          );
        });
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

  /// Duplicates an active document and its page rows with a unique `" (copy)"`
  /// title in one transaction.
  ///
  /// NOTE: Copied page rows reuse the same vault relative paths in this phase;
  /// the file vault layer (`F-002`/`F-008`) will copy underlying page files
  /// before committing once wired.
  Future<DocumentRow?> duplicate(String documentId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<DocumentRow?>(() async {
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

      final String copyTitle = pickUniqueCopyTitle(source.title, usedKeys);
      final String copyKey = normalizeNameKey(copyTitle);
      final String copyId = _idGenerator.nextId();

      await into(documents).insert(
        DocumentsCompanion.insert(
          id: copyId,
          title: copyTitle,
          titleKey: copyKey,
          folderId: Value<String?>(source.folderId),
          pageCount: Value<int>(source.pageCount),
          sizeBytes: Value<int>(source.sizeBytes),
          isFavorite: Value<bool>(source.isFavorite),
          isLocked: Value<bool>(source.isLocked),
          createdAtMs: ts,
          modifiedAtMs: ts,
        ),
      );

      final List<PageRow> sourcePages = await (select(pages)
            ..where((Pages t) => t.documentId.equals(documentId))
            ..orderBy(<OrderingTerm Function(Pages)>[
              (Pages t) => OrderingTerm.asc(t.pageIndex),
            ]))
          .get();

      if (sourcePages.isNotEmpty) {
        await batch((Batch b) {
          b.insertAll(
            pages,
            <PagesCompanion>[
              for (final PageRow p in sourcePages)
                PagesCompanion.insert(
                  id: _idGenerator.nextId(),
                  documentId: copyId,
                  pageIndex: p.pageIndex,
                  originalRelPath: p.originalRelPath,
                  processedRelPath: Value<String?>(p.processedRelPath),
                  thumbRelPath: Value<String?>(p.thumbRelPath),
                  widthPx: p.widthPx,
                  heightPx: p.heightPx,
                  sizeBytes: p.sizeBytes,
                  rotationQuarterTurns: Value<int>(p.rotationQuarterTurns),
                  filterKey: Value<String>(p.filterKey),
                  createdAtMs: ts,
                ),
            ],
          );
        });
      }

      return getById(copyId);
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
