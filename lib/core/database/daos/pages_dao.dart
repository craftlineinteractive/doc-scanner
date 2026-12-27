import 'package:drift/drift.dart';

import '../../errors/app_failure.dart';
import '../../models/page_edits.dart';
import '../../utils/id_generator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/pages_table.dart';
import 'documents_helpers.dart';

part 'pages_dao.g.dart';

const int _kReorderTempOffset = 1000000;

/// Transactional data access for page ordering, deletion & processing updates.
@DriftAccessor(tables: <Type>[Pages, Documents])
class PagesDao extends DatabaseAccessor<AppDatabase> with _$PagesDaoMixin {
  PagesDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
    IdGenerator? idGenerator,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs,
       _idGenerator = idGenerator ?? attachedDatabase.idGenerator;

  final ClockMs _clockMs;
  final IdGenerator _idGenerator;

  /// Appends [newPages] after existing pages of [documentId] and updates totals.
  Future<List<PageRow>> insertAll(
    String documentId,
    List<NewPageInput> newPages, {
    int? nowMs,
  }) async {
    if (newPages.isEmpty) return const <PageRow>[];
    for (final NewPageInput item in newPages) {
      assertValidPageRelPaths(
        originalRelPath: item.originalRelPath,
        processedRelPath: item.processedRelPath,
        thumbRelPath: item.thumbRelPath,
      );
    }
    final int ts = nowMs ?? _clockMs();
    return transaction<List<PageRow>>(() async {
      final List<PageRow> existing = await listForDocument(documentId);
      final int startIndex =
          existing.isEmpty ? 0 : existing.last.pageIndex + 1;
      final List<String> createdIds = <String>[];

      await batch((Batch b) {
        for (int i = 0; i < newPages.length; i++) {
          final String id = _idGenerator.nextId();
          createdIds.add(id);
          final NewPageInput item = newPages[i];
          b.insert(
            pages,
            PagesCompanion.insert(
              id: id,
              documentId: documentId,
              pageIndex: startIndex + i,
              originalRelPath: item.originalRelPath,
              processedRelPath: Value<String?>(item.processedRelPath),
              thumbRelPath: Value<String?>(item.thumbRelPath),
              widthPx: item.widthPx,
              heightPx: item.heightPx,
              sizeBytes: item.sizeBytes,
              rotationQuarterTurns: Value<int>(item.rotationQuarterTurns),
              filterKey: Value<String>(item.filterKey),
              cropCorners: Value<String?>(item.edits.cornersText),
              cropShapeKey: Value<String?>(item.edits.shapeKey),
              contentDegrees: Value<double?>(item.edits.degrees),
              isFlipped: Value<bool>(item.edits.isFlipped),
              filterStrength: Value<double>(item.edits.filterStrength),
              createdAtMs: ts,
            ),
          );
        }
      });

      await _refreshDocumentTotals(documentId, ts);
      return (select(pages)
            ..where(($PagesTable t) => t.id.isIn(createdIds))
            ..orderBy(<OrderingTerm Function($PagesTable)>[
              ($PagesTable t) => OrderingTerm.asc(t.pageIndex),
            ]))
          .get();
    });
  }

  /// Returns all pages of [documentId] ordered by `pageIndex ASC`.
  Future<List<PageRow>> listForDocument(String documentId) {
    return (select(pages)
          ..where(($PagesTable t) => t.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function($PagesTable)>[
            ($PagesTable t) => OrderingTerm.asc(t.pageIndex),
          ]))
        .get();
  }

  /// First page of [documentId], or `null` when it has none.
  Future<PageRow?> firstPage(String documentId) {
    return (select(pages)
          ..where(($PagesTable t) => t.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function($PagesTable)>[
            ($PagesTable t) => OrderingTerm.asc(t.pageIndex),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Records the thumbnail of [pageId]. The document does not count as
  /// changed by this.
  Future<void> setThumbnail(String pageId, String thumbRelPath) async {
    assertValidPageRelPaths(thumbRelPath: thumbRelPath);
    await (update(pages)..where(($PagesTable t) => t.id.equals(pageId))).write(
      PagesCompanion(thumbRelPath: Value<String?>(thumbRelPath)),
    );
  }

  /// Reorders all pages of [documentId] using a positive two-pass offset
  /// (`+ 1000000`) inside a single transaction to satisfy both
  /// `CHECK (page_index >= 0)` and `UNIQUE (document_id, page_index)`.
  Future<void> reorder(
    String documentId,
    List<String> orderedPageIds, {
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    await transaction<void>(() async {
      final List<PageRow> existing = await listForDocument(documentId);
      final Set<String> existingIds = existing.map((PageRow p) => p.id).toSet();
      final Set<String> requestedIds = orderedPageIds.toSet();
      if (orderedPageIds.length != existing.length ||
          requestedIds.length != existingIds.length ||
          !existingIds.containsAll(requestedIds)) {
        throw const AppException(
          AppFailure.validation('Page list does not match document pages'),
        );
      }
      if (existing.isEmpty) return;

      await batch((Batch b) {
        for (int i = 0; i < orderedPageIds.length; i++) {
          b.update(
            pages,
            PagesCompanion(pageIndex: Value<int>(_kReorderTempOffset + i)),
            where: ($PagesTable t) => t.id.equals(orderedPageIds[i]),
          );
        }
        for (int i = 0; i < orderedPageIds.length; i++) {
          b.update(
            pages,
            PagesCompanion(pageIndex: Value<int>(i)),
            where: ($PagesTable t) => t.id.equals(orderedPageIds[i]),
          );
        }
      });

      await (update(documents)
            ..where(($DocumentsTable t) => t.id.equals(documentId)))
          .write(DocumentsCompanion(modifiedAtMs: Value<int>(ts)));
    });
  }

  /// Deletes [pageId] from [documentId], closes any `pageIndex` gap, and
  /// updates the parent document's cached totals atomically.
  Future<bool> deletePage(
    String documentId,
    String pageId, {
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<bool>(() async {
      final int removed = await (delete(pages)
            ..where(
              ($PagesTable t) =>
                  t.id.equals(pageId) & t.documentId.equals(documentId),
            ))
          .go();
      if (removed == 0) return false;

      final List<PageRow> remaining = await listForDocument(documentId);
      if (remaining.isNotEmpty) {
        await batch((Batch b) {
          for (int i = 0; i < remaining.length; i++) {
            b.update(
              pages,
              PagesCompanion(pageIndex: Value<int>(_kReorderTempOffset + i)),
              where: ($PagesTable t) => t.id.equals(remaining[i].id),
            );
          }
          for (int i = 0; i < remaining.length; i++) {
            b.update(
              pages,
              PagesCompanion(pageIndex: Value<int>(i)),
              where: ($PagesTable t) => t.id.equals(remaining[i].id),
            );
          }
        });
      }

      await _refreshDocumentTotals(documentId, ts);
      return true;
    });
  }

  /// Updates rendered/processed output metadata for [pageId] and parent totals.
  Future<void> updateProcessed(
    String pageId, {
    required String? processedRelPath,
    required String? thumbRelPath,
    required int widthPx,
    required int heightPx,
    required int sizeBytes,
    int? nowMs,
  }) async {
    assertValidPageRelPaths(
      processedRelPath: processedRelPath,
      thumbRelPath: thumbRelPath,
    );
    final int ts = nowMs ?? _clockMs();
    await transaction<void>(() async {
      final PageRow? page = await (select(
        pages,
      )..where(($PagesTable t) => t.id.equals(pageId))).getSingleOrNull();
      if (page == null) return;

      await (update(pages)..where(($PagesTable t) => t.id.equals(pageId))).write(
        PagesCompanion(
          processedRelPath: Value<String?>(processedRelPath),
          thumbRelPath: Value<String?>(thumbRelPath),
          widthPx: Value<int>(widthPx),
          heightPx: Value<int>(heightPx),
          sizeBytes: Value<int>(sizeBytes),
        ),
      );
      await _refreshDocumentTotals(page.documentId, ts);
    });
  }

  /// Updates `rotationQuarterTurns` (0..3) on [pageId].
  Future<void> setRotation(
    String pageId,
    int quarterTurns, {
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    await transaction<void>(() async {
      final PageRow? page = await (select(
        pages,
      )..where(($PagesTable t) => t.id.equals(pageId))).getSingleOrNull();
      if (page == null) return;
      await (update(pages)..where(($PagesTable t) => t.id.equals(pageId))).write(
        PagesCompanion(rotationQuarterTurns: Value<int>(quarterTurns)),
      );
      await (update(documents)
            ..where(($DocumentsTable t) => t.id.equals(page.documentId)))
          .write(DocumentsCompanion(modifiedAtMs: Value<int>(ts)));
    });
  }

  /// Stores everything needed to make [pageId] again from its original, in one
  /// step.
  Future<void> setEdits(
    String pageId, {
    required int quarterTurns,
    required String filterKey,
    required PageEdits edits,
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    await transaction<void>(() async {
      final PageRow? page = await (select(
        pages,
      )..where(($PagesTable t) => t.id.equals(pageId))).getSingleOrNull();
      if (page == null) return;
      await (update(pages)..where(($PagesTable t) => t.id.equals(pageId))).write(
        PagesCompanion(
          rotationQuarterTurns: Value<int>(quarterTurns),
          filterKey: Value<String>(filterKey),
          cropCorners: Value<String?>(edits.cornersText),
          cropShapeKey: Value<String?>(edits.shapeKey),
          contentDegrees: Value<double?>(edits.degrees),
          isFlipped: Value<bool>(edits.isFlipped),
          filterStrength: Value<double>(edits.filterStrength),
        ),
      );
      await (update(documents)
            ..where(($DocumentsTable t) => t.id.equals(page.documentId)))
          .write(DocumentsCompanion(modifiedAtMs: Value<int>(ts)));
    });
  }

  /// Updates `filterKey` on [pageId].
  Future<void> setFilter(
    String pageId,
    String filterKey, {
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    await transaction<void>(() async {
      final PageRow? page = await (select(
        pages,
      )..where(($PagesTable t) => t.id.equals(pageId))).getSingleOrNull();
      if (page == null) return;
      await (update(pages)..where(($PagesTable t) => t.id.equals(pageId))).write(
        PagesCompanion(filterKey: Value<String>(filterKey)),
      );
      await (update(documents)
            ..where(($DocumentsTable t) => t.id.equals(page.documentId)))
          .write(DocumentsCompanion(modifiedAtMs: Value<int>(ts)));
    });
  }

  /// Returns the de-duplicated set of all non-null original, processed, and
  /// thumbnail vault relative paths across ALL pages — including pages belonging
  /// to trashed documents (`deleted_at_ms IS NOT NULL`).
  Future<Set<String>> allReferencedRelPaths() async {
    final JoinedSelectStatement<HasResultSet, dynamic> q = selectOnly(pages)
      ..addColumns(<Expression<Object>>[
        pages.originalRelPath,
        pages.processedRelPath,
        pages.thumbRelPath,
      ]);
    final List<TypedResult> rows = await q.get();
    final Set<String> paths = <String>{};
    for (final TypedResult row in rows) {
      final String? orig = row.read(pages.originalRelPath);
      final String? proc = row.read(pages.processedRelPath);
      final String? thumb = row.read(pages.thumbRelPath);
      if (orig != null) paths.add(orig);
      if (proc != null) paths.add(proc);
      if (thumb != null) paths.add(thumb);
    }
    return paths;
  }

  Future<void> _refreshDocumentTotals(String documentId, int ts) async {
    final Expression<int> cntExpr = pages.id.count();
    final Expression<int> sumExpr = pages.sizeBytes.sum();
    final TypedResult row = await (selectOnly(pages)
          ..addColumns(<Expression<Object>>[cntExpr, sumExpr])
          ..where(pages.documentId.equals(documentId)))
        .getSingle();
    await (update(documents)
          ..where(($DocumentsTable t) => t.id.equals(documentId)))
        .write(
          DocumentsCompanion(
            pageCount: Value<int>(row.read(cntExpr) ?? 0),
            sizeBytes: Value<int>(row.read(sumExpr) ?? 0),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }
}
