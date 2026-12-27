import '../../../core/constants/app_limits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/trash_dao_helper.dart';
import '../../../core/database/database_models.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/storage/vault.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/serial_write_queue.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../home/domain/library_types.dart';
import '../domain/trash_item.dart';
import '../domain/trash_labels.dart';
import '../domain/trash_repository.dart';

/// Persistent Drift + [Vault] implementation of [PersistentTrashRepository].
///
/// Always deletes database rows first inside one serialized transaction, then
/// unlinks ONLY the returned relative paths from [Vault] without throwing if
/// file removal fails (missing/unlinked files are swept cleanly later).
/// Logs counts only — never logs names, titles, paths, or IDs.
class DatabaseTrashRepository implements PersistentTrashRepository {
  DatabaseTrashRepository({
    required this.db,
    this.vault,
    this.vaultResolver,
    SerialWriteQueue? writeQueue,
    AppClock? clock,
    Duration Function()? perFileDelayReader,
  }) : _queue = writeQueue ?? SerialWriteQueue(),
       _clock = clock ?? DateTime.now,
       _perFileDelayReader = perFileDelayReader ?? (() => Duration.zero);

  final AppDatabase db;
  Vault? vault;
  final Future<Vault> Function()? vaultResolver;
  final SerialWriteQueue _queue;
  final AppClock _clock;
  final Duration Function() _perFileDelayReader;

  @override
  bool get isPersistent => true;

  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];

  int _nowMs() => _clock().millisecondsSinceEpoch;

  Future<Vault?> _resolveVaultOrNull() async {
    if (vault != null) return vault;
    if (vaultResolver == null) return null;
    return vault = await vaultResolver!();
  }

  @override
  Stream<List<TrashItem>> watchTrashedItems() => db.trashDao.watchTrashed().map((snapshot) {
    final int nowMs = _nowMs();
    final Map<String, int> docsPerFolder = <String, int>{};
    for (final DocumentRow doc in snapshot.documents) {
      final String? parent = doc.deletedWithFolderId;
      if (parent != null) docsPerFolder[parent] = (docsPerFolder[parent] ?? 0) + 1;
    }
    final Map<String, int> foldersPerFolder = <String, int>{};
    for (final FolderRow folder in snapshot.folders) {
      final String? parent = folder.deletedWithFolderId;
      if (parent != null) {
        foldersPerFolder[parent] = (foldersPerFolder[parent] ?? 0) + 1;
      }
    }
    final List<({int deletedAtMs, TrashItem item})> combined = <({int deletedAtMs, TrashItem item})>[
      for (final FolderRow folder in snapshot.folders)
        if (folder.deletedWithFolderId == null) (
          deletedAtMs: folder.deletedAtMs ?? nowMs,
          item: _mapFolder(folder, itemCount: docsPerFolder[folder.id] ?? 0, nowMs: nowMs)
              .copyWith(folderCount: foldersPerFolder[folder.id] ?? 0),
        ),
      for (final DocumentRow doc in snapshot.documents)
        if (doc.deletedWithFolderId == null)
          (deletedAtMs: doc.deletedAtMs ?? nowMs, item: _mapDocument(doc, nowMs: nowMs)),
    ]..sort((a, b) => b.deletedAtMs.compareTo(a.deletedAtMs));
    return combined.map((e) => e.item).toList();
  });

  TrashItem _mapFolder(FolderRow row, {required int itemCount, required int nowMs}) {
    final int deletedAtMs = row.deletedAtMs ?? nowMs;
    final (String full, String shortLabel) = formatTrashDeletedLabels(deletedAtMs, nowMs);
    return TrashItem(
      id: row.id,
      title: row.name,
      isFolder: true,
      itemCount: itemCount,
      typeBadge: 'FOLDER',
      deletedLabel: full,
      shortDeletedLabel: shortLabel,
      daysLeft: computeTrashDaysLeft(deletedAtMs, nowMs),
    );
  }

  TrashItem _mapDocument(DocumentRow row, {required int nowMs}) {
    final int deletedAtMs = row.deletedAtMs ?? nowMs;
    final (String full, String shortLabel) = formatTrashDeletedLabels(deletedAtMs, nowMs);
    final MockDocumentVariant variant =
        MockDocumentVariant.values[row.id.hashCode.abs() % MockDocumentVariant.values.length];
    return TrashItem(
      id: row.id,
      title: row.title,
      pageCount: row.pageCount,
      typeBadge: 'A4 PDF',
      deletedLabel: full,
      shortDeletedLabel: shortLabel,
      daysLeft: computeTrashDaysLeft(deletedAtMs, nowMs),
      variant: variant,
    );
  }

  @override
  Future<LibraryRestoreResult> restoreItem(TrashItem item) =>
      _queue.run('trash.restoreItem', () => _restoreItemImpl(item));

  Future<LibraryRestoreResult> _restoreItemImpl(TrashItem item) async {
    if (item.isFolder) {
      final FolderRestoreOutcome out = await db.foldersDao.restore(item.id, nowMs: _nowMs());
      switch (out) {
        case FolderRestoreOk(:final List<String> restoredDocumentIds):
          AppLogger.instance.i('Folder restored from trash', <String, Object?>{
            'restoredDocs': restoredDocumentIds.length,
          });
          return LibraryRestoreResult(restoredIds: <String>[item.id, ...restoredDocumentIds]);
        case FolderRestoreConflict():
          return const LibraryRestoreResult(
            restoredIds: <String>[],
            conflictMessage: 'A folder with this name already exists. Rename or delete it first.',
          );
        case FolderRestoreNotFound():
          return const LibraryRestoreResult(restoredIds: <String>[]);
      }
    }
    final TrashRestoreOutcome out = await db.trashDao.restoreDocuments(<String>[item.id], nowMs: _nowMs());
    return LibraryRestoreResult(restoredIds: out.restoredIds, restoredToRootIds: out.restoredToRootIds);
  }

  @override
  Future<LibraryRestoreResult> restoreAll(List<TrashItem> items) => _queue.run('trash.restoreAll', () async {
    if (items.isEmpty) return const LibraryRestoreResult(restoredIds: <String>[]);
    final List<String> restoredIds = <String>[];
    final List<String> restoredToRootIds = <String>[];
    String? conflictMsg;
    for (final TrashItem folder in items.where((i) => i.isFolder)) {
      final LibraryRestoreResult res = await _restoreItemImpl(folder);
      if (res.hasConflict) {
        conflictMsg ??= res.conflictMessage;
      } else {
        restoredIds.addAll(res.restoredIds);
      }
    }
    final List<String> docIds = items.where((i) => !i.isFolder).map((i) => i.id).toList();
    if (docIds.isNotEmpty) {
      final TrashRestoreOutcome out = await db.trashDao.restoreDocuments(docIds, nowMs: _nowMs());
      restoredIds.addAll(out.restoredIds);
      restoredToRootIds.addAll(out.restoredToRootIds);
    }
    return LibraryRestoreResult(
      restoredIds: restoredIds,
      restoredToRootIds: restoredToRootIds,
      conflictMessage: conflictMsg,
    );
  });

  @override
  Future<void> revertRestore({
    required List<String> restoredDocIds,
    required List<String> restoredFolderIds,
  }) => _queue.run('trash.revertRestore', () async {
    final int ts = _nowMs();
    for (final String fId in restoredFolderIds) {
      await db.foldersDao.softDelete(fId, nowMs: ts);
    }
    if (restoredDocIds.isNotEmpty) {
      await db.trashDao.softDeleteDocuments(restoredDocIds, nowMs: ts);
    }
  });

  Future<({int deleted, int failed})> _unlinkPaths(List<String> relPaths) async {
    if (relPaths.isEmpty) return (deleted: 0, failed: 0);
    final Vault? vault = await _resolveVaultOrNull();
    if (vault == null) return (deleted: 0, failed: 0);
    final Duration delay = _perFileDelayReader();
    int deleted = 0;
    int failed = 0;
    for (final String rel in relPaths) {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      try {
        if (await vault.delete(rel)) deleted++;
      } catch (_) {
        failed++;
      }
    }
    return (deleted: deleted, failed: failed);
  }

  @override
  Future<TrashDeleteResult> hardDeleteItems(List<TrashItem> items) =>
      _queue.run('trash.deleteForever', () async {
        if (items.isEmpty) return const TrashDeleteResult.ok();
        final List<String> folderIds = items.where((i) => i.isFolder).map((i) => i.id).toList();
        final List<String> docIds = items.where((i) => !i.isFolder).map((i) => i.id).toList();

        HardDeleteOk? committed;
        try {
          committed = await db.transaction<HardDeleteOk?>(() async {
            final Set<String> paths = <String>{};
            final List<String> delFolders = <String>[];
            final List<String> delDocs = <String>[];
            if (folderIds.isNotEmpty) {
              final HardDeleteResult fRes = await db.trashDao.hardDeleteFolders(folderIds);
              if (fRes is! HardDeleteOk) throw const _RefusedTxMarker();
              delFolders.addAll(fRes.deletedFolderIds);
              delDocs.addAll(fRes.deletedDocumentIds);
              paths.addAll(fRes.relativePathsToDelete);
            }
            if (docIds.isNotEmpty) {
              final HardDeleteResult dRes = await db.trashDao.hardDeleteDocuments(docIds);
              if (dRes is! HardDeleteOk) throw const _RefusedTxMarker();
              delDocs.addAll(dRes.deletedDocumentIds);
              paths.addAll(dRes.relativePathsToDelete);
            }
            return HardDeleteOk(
              deletedFolderIds: delFolders,
              deletedDocumentIds: delDocs,
              relativePathsToDelete: paths.toList(),
            );
          });
        } on _RefusedTxMarker {
          return const TrashDeleteResult.refused();
        }
        if (committed == null) return const TrashDeleteResult.refused();

        final fileRes = await _unlinkPaths(committed.relativePathsToDelete);
        AppLogger.instance.i('Trash items deleted permanently', <String, Object?>{
          'folders': committed.deletedFolderIds.length,
          'docs': committed.deletedDocumentIds.length,
          'filesDeleted': fileRes.deleted,
          'vaultFailures': fileRes.failed,
        });
        return TrashDeleteResult.ok(
          deletedFolders: committed.deletedFolderIds.length,
          deletedDocuments: committed.deletedDocumentIds.length,
          deletedFiles: fileRes.deleted,
          vaultFailures: fileRes.failed,
        );
      });

  @override
  Future<TrashDeleteResult> emptyTrash() => _queue.run('trash.emptyTrash', () async {
    final HardDeleteOk committed = await db.trashDao.emptyTrashAll();
    final fileRes = await _unlinkPaths(committed.relativePathsToDelete);
    AppLogger.instance.i('Trash emptied permanently', <String, Object?>{
      'folders': committed.deletedFolderIds.length,
      'docs': committed.deletedDocumentIds.length,
      'filesDeleted': fileRes.deleted,
      'vaultFailures': fileRes.failed,
    });
    return TrashDeleteResult.ok(
      deletedFolders: committed.deletedFolderIds.length,
      deletedDocuments: committed.deletedDocumentIds.length,
      deletedFiles: fileRes.deleted,
      vaultFailures: fileRes.failed,
    );
  });

  @override
  Future<TrashPurgeResult> purgeExpiredBatch({
    required int nowMs,
    int retentionDays = AppLimits.trashRetentionDays,
    int batchSize = 100,
  }) => _queue.run('trash.purgeBatch', () async {
    final TrashPurgeBatchResult committed = await db.trashDao.purgeExpiredBatch(
      nowMs,
      retentionDays: retentionDays,
      maxDocuments: batchSize,
    );
    final fileRes = await _unlinkPaths(committed.relativePathsToDelete);
    return TrashPurgeResult(
      deletedFolders: committed.deletedFolders,
      deletedDocuments: committed.deletedDocuments,
      deletedFiles: fileRes.deleted,
      vaultFailures: fileRes.failed,
      remainingExpired: committed.remainingExpired,
    );
  });

  @override
  Future<int> countExpired(int nowMs, {int retentionDays = AppLimits.trashRetentionDays}) =>
      db.trashDao.countExpired(nowMs, retentionDays: retentionDays);

  @override
  Future<int> maxKnownTimestampMs() => db.trashDao.maxKnownTimestampMs();

  @override
  Future<void> dispose() async {}
}

class _RefusedTxMarker implements Exception {
  const _RefusedTxMarker();
}
