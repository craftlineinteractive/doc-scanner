import 'dart:async';

import 'package:drift/drift.dart';

import '../app_database.dart';

/// All-or-nothing typed outcome for hard delete operations on Trash items.
sealed class HardDeleteResult {
  const HardDeleteResult();
}

final class HardDeleteOk extends HardDeleteResult {
  const HardDeleteOk({
    required this.deletedFolderIds,
    required this.deletedDocumentIds,
    required this.relativePathsToDelete,
  });

  static const HardDeleteOk empty = HardDeleteOk(
    deletedFolderIds: <String>[],
    deletedDocumentIds: <String>[],
    relativePathsToDelete: <String>[],
  );

  final List<String> deletedFolderIds;
  final List<String> deletedDocumentIds;
  final List<String> relativePathsToDelete;
}

enum HardDeleteRefusalReason { activeItem, missingItem }

final class HardDeleteRefused extends HardDeleteResult {
  const HardDeleteRefused(this.reason);
  final HardDeleteRefusalReason reason;
}

/// Capped batch purge outcome including remaining expired document count.
final class TrashPurgeBatchResult {
  const TrashPurgeBatchResult({
    required this.deletedFolders,
    required this.deletedDocuments,
    required this.remainingExpired,
    required this.relativePathsToDelete,
  });

  final int deletedFolders;
  final int deletedDocuments;
  final int remainingExpired;
  final List<String> relativePathsToDelete;
}

/// Counts and summed stored bytes for items currently in Trash.
final class TrashCountsSnapshot {
  const TrashCountsSnapshot({
    required this.folderCount,
    required this.documentCount,
    required this.totalBytes,
  });

  final int folderCount;
  final int documentCount;
  final int totalBytes;
}

/// Collects deduplicated vault relative file paths across [documentIds].
Future<List<String>> collectDeduplicatedPagePaths(
  AppDatabase db,
  List<String> documentIds,
) async {
  if (documentIds.isEmpty) return const <String>[];
  final List<PageRow> rows = await (db.select(
    db.pages,
  )..where(($PagesTable t) => t.documentId.isIn(documentIds))).get();
  final Set<String> seen = <String>{};
  final List<String> paths = <String>[];
  void addPath(String? p) {
    if (p != null && seen.add(p)) paths.add(p);
  }

  for (final PageRow p in rows) {
    addPath(p.originalRelPath);
    addPath(p.processedRelPath);
    addPath(p.thumbRelPath);
  }
  return paths;
}

/// Deletes empty trashed folders, optionally restricted to `deletedAtMs <= maxDeletedAtMs`.
Future<List<String>> deleteEmptyTrashedFolders(
  AppDatabase db, {
  int? maxDeletedAtMs,
}) async {
  final List<FolderRow> trashedFolders = await (db.select(db.folders)
        ..where(($FoldersTable t) {
          Expression<bool> pred = t.deletedAtMs.isNotNull();
          if (maxDeletedAtMs != null) {
            pred = pred & t.deletedAtMs.isSmallerOrEqualValue(maxDeletedAtMs);
          }
          return pred;
        }))
      .get();
  if (trashedFolders.isEmpty) return const <String>[];

  final List<String> candidateIds =
      trashedFolders.map((FolderRow f) => f.id).toList();
  final List<DocumentRow> referencingDocs = await (db.select(
    db.documents,
  )..where(($DocumentsTable t) => t.folderId.isIn(candidateIds))).get();
  final Set<String> occupiedFolderIds = <String>{
    for (final DocumentRow d in referencingDocs) ...<String>[
      ?d.folderId,
      // Only the outermost folder is listed, so it stays until all is gone.
      ?d.deletedWithFolderId,
    ],
  };

  final List<String> deletable = candidateIds
      .where((String id) => !occupiedFolderIds.contains(id))
      .toList();
  if (deletable.isNotEmpty) {
    await (db.delete(
      db.folders,
    )..where(($FoldersTable t) => t.id.isIn(deletable))).go();
  }
  return deletable;
}

/// Queries all currently trashed folders and documents ordered newest first.
Future<({List<FolderRow> folders, List<DocumentRow> documents})>
queryCombinedTrash(AppDatabase db) async {
  final List<FolderRow> folderRows =
      await (db.select(db.folders)
            ..where(($FoldersTable t) => t.deletedAtMs.isNotNull())
            ..orderBy(<OrderingTerm Function($FoldersTable)>[
              ($FoldersTable t) => OrderingTerm.desc(t.deletedAtMs),
              ($FoldersTable t) => OrderingTerm.asc(t.id),
            ]))
          .get();
  final List<DocumentRow> docRows =
      await (db.select(db.documents)
            ..where(($DocumentsTable t) => t.deletedAtMs.isNotNull())
            ..orderBy(<OrderingTerm Function($DocumentsTable)>[
              ($DocumentsTable t) => OrderingTerm.desc(t.deletedAtMs),
              ($DocumentsTable t) => OrderingTerm.asc(t.id),
            ]))
          .get();
  return (folders: folderRows, documents: docRows);
}

/// Watches trashed folders and documents as a combined stream.
Stream<({List<FolderRow> folders, List<DocumentRow> documents})>
watchCombinedTrash(AppDatabase db) {
  late StreamController<({List<FolderRow> folders, List<DocumentRow> documents})>
      controller;
  StreamSubscription<List<FolderRow>>? foldersSub;
  StreamSubscription<List<DocumentRow>>? docsSub;
  List<FolderRow>? latestFolders;
  List<DocumentRow>? latestDocs;

  void tryEmit() {
    if (controller.isClosed) return;
    if (latestFolders != null && latestDocs != null) {
      controller.add((folders: latestFolders!, documents: latestDocs!));
    }
  }

  controller = StreamController<
    ({List<FolderRow> folders, List<DocumentRow> documents})
  >.broadcast(
    onListen: () {
      foldersSub =
          (db.select(db.folders)
                ..where(($FoldersTable t) => t.deletedAtMs.isNotNull())
                ..orderBy(<OrderingTerm Function($FoldersTable)>[
                  ($FoldersTable t) => OrderingTerm.desc(t.deletedAtMs),
                  ($FoldersTable t) => OrderingTerm.asc(t.id),
                ]))
              .watch()
              .listen(
                (List<FolderRow> rows) {
                  latestFolders = rows;
                  tryEmit();
                },
                onError: controller.addError,
              );
      docsSub =
          (db.select(db.documents)
                ..where(($DocumentsTable t) => t.deletedAtMs.isNotNull())
                ..orderBy(<OrderingTerm Function($DocumentsTable)>[
                  ($DocumentsTable t) => OrderingTerm.desc(t.deletedAtMs),
                  ($DocumentsTable t) => OrderingTerm.asc(t.id),
                ]))
              .watch()
              .listen(
                (List<DocumentRow> rows) {
                  latestDocs = rows;
                  tryEmit();
                },
                onError: controller.addError,
              );
    },
    onCancel: () async {
      await foldersSub?.cancel();
      await docsSub?.cancel();
      foldersSub = null;
      docsSub = null;
    },
  );
  return controller.stream;
}
