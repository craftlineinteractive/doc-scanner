import 'dart:async';

import '../../../core/constants/app_limits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_models.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../home/domain/library_types.dart';
import '../domain/trash_bridge.dart';
import '../domain/trash_item.dart';

/// SQLite-backed interim [TrashBridge] for soft-deleted items & safe restore.
///
/// Permanent deletion (`Delete forever` / `Empty trash`) remains intentionally
/// stubbed until feature F-013 lands; this bridge never hard-deletes files.
class DatabaseTrashBridge implements TrashBridge {
  DatabaseTrashBridge({
    required this.db,
    required this.clock,
  });

  final AppDatabase db;
  final AppClock clock;

  @override
  bool get isPersistent => true;

  int _nowMs() => clock().millisecondsSinceEpoch;

  @override
  Stream<List<TrashItem>> watchTrashedItems() {
    return db.trashDao.watchTrashed().map((snapshot) {
      final int nowMs = _nowMs();
      final Map<String, int> docsPerTrashedFolder = <String, int>{};
      for (final DocumentRow doc in snapshot.documents) {
        final String? parent = doc.deletedWithFolderId;
        if (parent != null) {
          docsPerTrashedFolder[parent] =
              (docsPerTrashedFolder[parent] ?? 0) + 1;
        }
      }

      final List<_StampedTrashItem> combined = <_StampedTrashItem>[
        for (final FolderRow folder in snapshot.folders)
          _StampedTrashItem(
            deletedAtMs: folder.deletedAtMs ?? nowMs,
            item: _mapFolder(
              folder,
              itemCount: docsPerTrashedFolder[folder.id] ?? 0,
              nowMs: nowMs,
            ),
          ),
        for (final DocumentRow doc in snapshot.documents)
          if (doc.deletedWithFolderId == null)
            _StampedTrashItem(
              deletedAtMs: doc.deletedAtMs ?? nowMs,
              item: _mapDocument(doc, nowMs: nowMs),
            ),
      ];
      combined.sort((a, b) => b.deletedAtMs.compareTo(a.deletedAtMs));
      return combined.map((e) => e.item).toList();
    });
  }

  TrashItem _mapFolder(
    FolderRow row, {
    required int itemCount,
    required int nowMs,
  }) {
    final int deletedAtMs = row.deletedAtMs ?? nowMs;
    final (String full, String shortLabel) = _formatDeletedLabels(
      deletedAtMs,
      nowMs,
    );
    return TrashItem(
      id: row.id,
      title: row.name,
      isFolder: true,
      itemCount: itemCount,
      typeBadge: 'FOLDER',
      deletedLabel: full,
      shortDeletedLabel: shortLabel,
      daysLeft: _daysLeft(deletedAtMs, nowMs),
    );
  }

  TrashItem _mapDocument(DocumentRow row, {required int nowMs}) {
    final int deletedAtMs = row.deletedAtMs ?? nowMs;
    final (String full, String shortLabel) = _formatDeletedLabels(
      deletedAtMs,
      nowMs,
    );
    final MockDocumentVariant variant = MockDocumentVariant
        .values[row.id.hashCode.abs() % MockDocumentVariant.values.length];
    return TrashItem(
      id: row.id,
      title: row.title,
      pageCount: row.pageCount,
      typeBadge: 'A4 PDF',
      deletedLabel: full,
      shortDeletedLabel: shortLabel,
      daysLeft: _daysLeft(deletedAtMs, nowMs),
      variant: variant,
    );
  }

  static int _daysLeft(int deletedAtMs, int nowMs) {
    final int deltaMs = nowMs - deletedAtMs;
    final int elapsedDays = deltaMs <= 0
        ? 0
        : (deltaMs ~/ Duration.millisecondsPerDay);
    return (AppLimits.trashRetentionDays - elapsedDays).clamp(
      0,
      AppLimits.trashRetentionDays,
    );
  }

  static (String, String) _formatDeletedLabels(int deletedAtMs, int nowMs) {
    final int deltaMs = nowMs - deletedAtMs;
    if (deltaMs <= 0) {
      return ('Deleted just now', 'Just now');
    }
    final Duration diff = Duration(milliseconds: deltaMs);
    if (diff.inMinutes < 1) {
      return ('Deleted just now', 'Just now');
    }
    if (diff.inHours < 1) {
      final int m = diff.inMinutes;
      return ('Deleted ${m}m ago', '${m}m ago');
    }
    if (diff.inDays < 1) {
      final int h = diff.inHours;
      return ('Deleted ${h}h ago', '${h}h ago');
    }
    if (diff.inDays == 1) {
      return ('Deleted yesterday', 'Yesterday');
    }
    final int d = diff.inDays;
    return ('Deleted $d days ago', '${d}d ago');
  }

  @override
  Future<LibraryRestoreResult> restoreItem(TrashItem item) async {
    if (item.isFolder) {
      final FolderRestoreOutcome outcome = await db.foldersDao.restore(
        item.id,
        nowMs: _nowMs(),
      );
      switch (outcome) {
        case FolderRestoreOk(:final List<String> restoredDocumentIds):
          AppLogger.instance.i('Folder restored from trash', <String, Object?>{
            'restoredDocs': restoredDocumentIds.length,
          });
          return LibraryRestoreResult(
            restoredIds: <String>[item.id, ...restoredDocumentIds],
          );
        case FolderRestoreConflict():
          return const LibraryRestoreResult(
            restoredIds: <String>[],
            conflictMessage:
                'A folder with this name already exists. Rename or delete it first.',
          );
        case FolderRestoreNotFound():
          return const LibraryRestoreResult(restoredIds: <String>[]);
      }
    }

    final TrashRestoreOutcome out = await db.trashDao.restoreDocuments(
      <String>[item.id],
      nowMs: _nowMs(),
    );
    return LibraryRestoreResult(
      restoredIds: out.restoredIds,
      restoredToRootIds: out.restoredToRootIds,
    );
  }

  @override
  Future<LibraryRestoreResult> restoreAll(List<TrashItem> items) async {
    if (items.isEmpty) {
      return const LibraryRestoreResult(restoredIds: <String>[]);
    }
    final List<String> restoredIds = <String>[];
    final List<String> restoredToRootIds = <String>[];
    String? conflictMsg;

    for (final TrashItem folder in items.where((i) => i.isFolder)) {
      final LibraryRestoreResult res = await restoreItem(folder);
      if (res.hasConflict) {
        conflictMsg ??= res.conflictMessage;
      } else {
        restoredIds.addAll(res.restoredIds);
      }
    }

    final List<String> docIds =
        items.where((i) => !i.isFolder).map((i) => i.id).toList();
    if (docIds.isNotEmpty) {
      final TrashRestoreOutcome out = await db.trashDao.restoreDocuments(
        docIds,
        nowMs: _nowMs(),
      );
      restoredIds.addAll(out.restoredIds);
      restoredToRootIds.addAll(out.restoredToRootIds);
    }

    return LibraryRestoreResult(
      restoredIds: restoredIds,
      restoredToRootIds: restoredToRootIds,
      conflictMessage: conflictMsg,
    );
  }

  @override
  Future<void> revertRestore({
    required List<String> restoredDocIds,
    required List<String> restoredFolderIds,
  }) async {
    final int ts = _nowMs();
    for (final String fId in restoredFolderIds) {
      await db.foldersDao.softDelete(fId, nowMs: ts);
    }
    if (restoredDocIds.isNotEmpty) {
      await db.trashDao.softDeleteDocuments(restoredDocIds, nowMs: ts);
    }
  }

  @override
  Future<void> dispose() async {}
}

class _StampedTrashItem {
  const _StampedTrashItem({required this.deletedAtMs, required this.item});

  final int deletedAtMs;
  final TrashItem item;
}
