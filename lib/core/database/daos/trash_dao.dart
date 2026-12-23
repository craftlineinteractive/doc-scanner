import 'package:drift/drift.dart';

import '../../constants/app_limits.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/folders_table.dart';
import '../tables/pages_table.dart';
import 'trash_dao_helper.dart';
import 'trash_tx_helpers.dart';

part 'trash_dao.g.dart';

/// Transactional data access for Trash listing, restore, permanent delete,
/// capped 30-day purge & timestamp guard queries.
@DriftAccessor(tables: <Type>[Folders, Documents, Pages, ...<Type>[]])
class TrashDao extends DatabaseAccessor<AppDatabase> with _$TrashDaoMixin {
  TrashDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs;

  final ClockMs _clockMs;

  Stream<({List<FolderRow> folders, List<DocumentRow> documents})> watchTrashed() =>
      watchCombinedTrash(attachedDatabase);

  Future<({List<FolderRow> folders, List<DocumentRow> documents})> listTrashed() =>
      queryCombinedTrash(attachedDatabase);

  Future<int> softDeleteDocuments(
    List<String> documentIds, {
    int? nowMs,
  }) {
    if (documentIds.isEmpty) return Future<int>.value(0);
    final int ts = nowMs ?? _clockMs();
    return (update(documents)
          ..where(($DocumentsTable t) => t.id.isIn(documentIds) & t.deletedAtMs.isNull()))
        .write(
          DocumentsCompanion(
            deletedAtMs: Value<int>(ts),
            deletedWithFolderId: const Value<String?>(null),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }

  Future<TrashRestoreOutcome> restoreDocuments(
    List<String> documentIds, {
    int? nowMs,
  }) => restoreTrashedDocumentsInTx(attachedDatabase, documentIds, nowMs ?? _clockMs());

  Future<HardDeleteResult> hardDeleteDocuments(List<String> ids) =>
      hardDeleteDocumentsInTx(attachedDatabase, ids);

  Future<HardDeleteResult> hardDeleteFolders(List<String> ids) =>
      hardDeleteFoldersInTx(attachedDatabase, ids);

  Future<HardDeleteOk> emptyTrashAll() {
    return transaction<HardDeleteOk>(() async {
      final List<DocumentRow> trashedDocs = await (select(
        documents,
      )..where(($DocumentsTable t) => t.deletedAtMs.isNotNull())).get();
      final List<String> docIds = trashedDocs.map((d) => d.id).toList();
      final List<String> relPaths = await collectDeduplicatedPagePaths(attachedDatabase, docIds);
      if (docIds.isNotEmpty) {
        await (delete(documents)..where(($DocumentsTable t) => t.id.isIn(docIds))).go();
      }
      final List<String> deletedFolderIds = await deleteEmptyTrashedFolders(attachedDatabase);
      return HardDeleteOk(
        deletedFolderIds: deletedFolderIds,
        deletedDocumentIds: docIds,
        relativePathsToDelete: relPaths,
      );
    });
  }

  Future<TrashPurgeBatchResult> purgeExpiredBatch(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
    int maxDocuments = 100,
  }) {
    final int cutoffMs = nowMs - (retentionDays * Duration.millisecondsPerDay);
    return transaction<TrashPurgeBatchResult>(() async {
      final List<DocumentRow> expiredDocs = await (select(documents)
            ..where(
              ($DocumentsTable t) =>
                  t.deletedAtMs.isNotNull() & t.deletedAtMs.isSmallerOrEqualValue(cutoffMs),
            )
            ..orderBy(<OrderingTerm Function($DocumentsTable)>[
              ($DocumentsTable t) => OrderingTerm.asc(t.deletedAtMs),
              ($DocumentsTable t) => OrderingTerm.asc(t.id),
            ])
            ..limit(maxDocuments))
          .get();
      final List<String> docIds = expiredDocs.map((d) => d.id).toList();
      final List<String> relPaths = await collectDeduplicatedPagePaths(attachedDatabase, docIds);
      if (docIds.isNotEmpty) {
        await (delete(documents)..where(($DocumentsTable t) => t.id.isIn(docIds))).go();
      }
      final List<String> deletedFolders = await deleteEmptyTrashedFolders(
        attachedDatabase,
        maxDeletedAtMs: cutoffMs,
      );
      final int remaining = await countExpiredDocs(attachedDatabase, cutoffMs);
      return TrashPurgeBatchResult(
        deletedFolders: deletedFolders.length,
        deletedDocuments: docIds.length,
        remainingExpired: remaining,
        relativePathsToDelete: relPaths,
      );
    });
  }

  Future<int> countExpired(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
  }) => countExpiredDocs(
    attachedDatabase,
    nowMs - (retentionDays * Duration.millisecondsPerDay),
  );

  Future<TrashCountsSnapshot> countsAndBytes() =>
      queryTrashCountsAndBytes(attachedDatabase);

  Future<int> maxKnownTimestampMs() => queryMaxKnownTimestampMs(attachedDatabase);

  /// Legacy compatibility wrapper returning all expired documents without cap.
  Future<TrashPurgeOutcome> purgeExpired(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
  }) {
    final int cutoffMs = nowMs - (retentionDays * Duration.millisecondsPerDay);
    return transaction<TrashPurgeOutcome>(() async {
      final List<DocumentRow> expiredDocs = await (select(documents)
            ..where(
              ($DocumentsTable t) =>
                  t.deletedAtMs.isNotNull() & t.deletedAtMs.isSmallerOrEqualValue(cutoffMs),
            ))
          .get();
      final List<String> docIds = expiredDocs.map((d) => d.id).toList();
      final List<String> relPaths = await collectDeduplicatedPagePaths(attachedDatabase, docIds);
      if (docIds.isNotEmpty) {
        await (delete(documents)..where(($DocumentsTable t) => t.id.isIn(docIds))).go();
      }
      final List<String> deletedFolders = await deleteEmptyTrashedFolders(
        attachedDatabase,
        maxDeletedAtMs: cutoffMs,
      );
      return TrashPurgeOutcome(
        deletedDocumentIds: docIds,
        deletedFolderIds: deletedFolders,
        relativeFilePaths: relPaths,
      );
    });
  }

  /// Legacy compatibility wrapper permanently deleting documents and folders.
  Future<TrashPurgeOutcome> deletePermanently({
    List<String> documentIds = const <String>[],
    List<String> folderIds = const <String>[],
  }) {
    return transaction<TrashPurgeOutcome>(() async {
      final Set<String> targetDocIds = documentIds.toSet();
      if (folderIds.isNotEmpty) {
        final List<DocumentRow> folderDocs = await (select(
          documents,
        )..where(($DocumentsTable t) => t.folderId.isIn(folderIds))).get();
        targetDocIds.addAll(folderDocs.map((d) => d.id));
      }
      final List<String> docList = targetDocIds.toList();
      final List<String> relPaths = await collectDeduplicatedPagePaths(attachedDatabase, docList);
      if (docList.isNotEmpty) {
        await (delete(documents)..where(($DocumentsTable t) => t.id.isIn(docList))).go();
      }
      if (folderIds.isNotEmpty) {
        await (delete(folders)..where(($FoldersTable t) => t.id.isIn(folderIds))).go();
      }
      return TrashPurgeOutcome(
        deletedDocumentIds: docList,
        deletedFolderIds: folderIds,
        relativeFilePaths: relPaths,
      );
    });
  }

  /// Legacy compatibility wrapper emptying Trash completely.
  Future<TrashPurgeOutcome> emptyTrash() async {
    final HardDeleteOk res = await emptyTrashAll();
    return TrashPurgeOutcome(
      deletedDocumentIds: res.deletedDocumentIds,
      deletedFolderIds: res.deletedFolderIds,
      relativeFilePaths: res.relativePathsToDelete,
    );
  }
}
