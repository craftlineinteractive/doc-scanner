import 'dart:async';

import 'package:drift/drift.dart';

import '../../constants/app_limits.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/folders_table.dart';
import '../tables/pages_table.dart';
import 'documents_helpers.dart';

part 'trash_dao.g.dart';

/// Transactional data access for soft delete, Trash restore & expiration purge.
@DriftAccessor(tables: <Type>[Folders, Documents, Pages])
class TrashDao extends DatabaseAccessor<AppDatabase> with _$TrashDaoMixin {
  TrashDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs;

  final ClockMs _clockMs;

  /// Lists trashed folders and documents, newest deleted first.
  Future<({List<FolderRow> folders, List<DocumentRow> documents})>
  listTrashed() async {
    final List<FolderRow> trashedFolders = await (select(folders)
          ..where(($FoldersTable t) => t.deletedAtMs.isNotNull())
          ..orderBy(<OrderingTerm Function($FoldersTable)>[
            ($FoldersTable t) => OrderingTerm.desc(t.deletedAtMs),
            ($FoldersTable t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    final List<DocumentRow> trashedDocs = await (select(documents)
          ..where(($DocumentsTable t) => t.deletedAtMs.isNotNull())
          ..orderBy(<OrderingTerm Function($DocumentsTable)>[
            ($DocumentsTable t) => OrderingTerm.desc(t.deletedAtMs),
            ($DocumentsTable t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    return (folders: trashedFolders, documents: trashedDocs);
  }

  /// Reactive broadcast stream combining trashed folders & documents cleanly.
  Stream<({List<FolderRow> folders, List<DocumentRow> documents})>
  watchTrashed() {
    late StreamController<
      ({List<FolderRow> folders, List<DocumentRow> documents})
    >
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
            (select(folders)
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
            (select(documents)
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

  /// Soft-deletes active [documentIds] directly (`deletedWithFolderId == null`).
  Future<int> softDeleteDocuments(
    List<String> documentIds, {
    int? nowMs,
  }) {
    if (documentIds.isEmpty) return Future<int>.value(0);
    final int ts = nowMs ?? _clockMs();
    return (update(documents)
          ..where(
            ($DocumentsTable t) =>
                t.id.isIn(documentIds) & t.deletedAtMs.isNull(),
          ))
        .write(
          DocumentsCompanion(
            deletedAtMs: Value<int>(ts),
            deletedWithFolderId: const Value<String?>(null),
            modifiedAtMs: Value<int>(ts),
          ),
        );
  }

  /// Restores trashed [documentIds]. Documents whose original folder is missing
  /// or still trashed move to root and are listed in `restoredToRootIds`.
  Future<TrashRestoreOutcome> restoreDocuments(
    List<String> documentIds, {
    int? nowMs,
  }) async {
    if (documentIds.isEmpty) {
      return const TrashRestoreOutcome(
        restoredIds: <String>[],
        restoredToRootIds: <String>[],
      );
    }
    final int ts = nowMs ?? _clockMs();
    return transaction<TrashRestoreOutcome>(() async {
      final List<DocumentRow> trashedDocs = await (select(documents)
            ..where(
              ($DocumentsTable t) =>
                  t.id.isIn(documentIds) & t.deletedAtMs.isNotNull(),
            ))
          .get();
      if (trashedDocs.isEmpty) {
        return const TrashRestoreOutcome(
          restoredIds: <String>[],
          restoredToRootIds: <String>[],
        );
      }

      final Set<String> activeFolderIds =
          (await (select(folders)
                    ..where(($FoldersTable t) => t.deletedAtMs.isNull()))
                  .get())
              .map((FolderRow f) => f.id)
              .toSet();

      final List<String> restoredIds = <String>[];
      final List<String> restoredToRootIds = <String>[];

      for (final DocumentRow doc in trashedDocs) {
        final bool parentActive =
            doc.folderId == null || activeFolderIds.contains(doc.folderId);
        final String? destFolderId = parentActive ? doc.folderId : null;
        if (!parentActive) {
          restoredToRootIds.add(doc.id);
        }

        final List<DocumentRow> siblings = await (select(documents)
              ..where(
                ($DocumentsTable t) =>
                    folderScopePredicate(t, destFolderId) &
                    t.deletedAtMs.isNull(),
              ))
            .get();
        final Set<String> occupied =
            siblings.map((DocumentRow d) => d.titleKey).toSet();
        final String finalTitle = occupied.contains(doc.titleKey)
            ? pickUniqueCopyTitle(doc.title, occupied)
            : doc.title;

        await (update(documents)
              ..where(($DocumentsTable t) => t.id.equals(doc.id)))
            .write(
              DocumentsCompanion(
                title: Value<String>(finalTitle),
                titleKey: Value<String>(normalizeNameKey(finalTitle)),
                folderId: Value<String?>(destFolderId),
                deletedAtMs: const Value<int?>(null),
                deletedWithFolderId: const Value<String?>(null),
                modifiedAtMs: Value<int>(ts),
              ),
            );
        restoredIds.add(doc.id);
      }

      return TrashRestoreOutcome(
        restoredIds: restoredIds,
        restoredToRootIds: restoredToRootIds,
      );
    });
  }

  /// Hard-deletes documents expired by `nowMs - deletedAtMs >= retentionDays * 86400000`,
  /// then expired empty folders, returning all vault relative paths to unlink.
  Future<TrashPurgeOutcome> purgeExpired(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
  }) async {
    final int cutoffMs = nowMs - (retentionDays * Duration.millisecondsPerDay);
    return transaction<TrashPurgeOutcome>(() async {
      final List<DocumentRow> expiredDocs = await (select(documents)
            ..where(
              ($DocumentsTable t) =>
                  t.deletedAtMs.isNotNull() &
                  t.deletedAtMs.isSmallerOrEqualValue(cutoffMs),
            ))
          .get();
      final List<String> expiredDocIds =
          expiredDocs.map((DocumentRow d) => d.id).toList();
      final List<String> relPaths = await _collectPagePaths(expiredDocIds);

      if (expiredDocIds.isNotEmpty) {
        await (delete(
          documents,
        )..where(($DocumentsTable t) => t.id.isIn(expiredDocIds))).go();
      }

      final List<String> deletedFolderIds = await _deleteEmptyExpiredFolders(
        maxDeletedAtMs: cutoffMs,
      );
      return TrashPurgeOutcome(
        deletedDocumentIds: expiredDocIds,
        deletedFolderIds: deletedFolderIds,
        relativeFilePaths: relPaths,
      );
    });
  }

  /// Permanently deletes explicit trashed documents and/or folders and returns
  /// the purged pages' relative paths.
  Future<TrashPurgeOutcome> deletePermanently({
    List<String> documentIds = const <String>[],
    List<String> folderIds = const <String>[],
  }) async {
    return transaction<TrashPurgeOutcome>(() async {
      final Set<String> targetDocIds = documentIds.toSet();
      if (folderIds.isNotEmpty) {
        final List<DocumentRow> folderDocs = await (select(documents)
              ..where(($DocumentsTable t) => t.folderId.isIn(folderIds)))
            .get();
        targetDocIds.addAll(folderDocs.map((DocumentRow d) => d.id));
      }
      final List<String> docList = targetDocIds.toList();
      final List<String> relPaths = await _collectPagePaths(docList);
      if (docList.isNotEmpty) {
        await (delete(
          documents,
        )..where(($DocumentsTable t) => t.id.isIn(docList))).go();
      }
      if (folderIds.isNotEmpty) {
        await (delete(
          folders,
        )..where(($FoldersTable t) => t.id.isIn(folderIds))).go();
      }
      return TrashPurgeOutcome(
        deletedDocumentIds: docList,
        deletedFolderIds: folderIds,
        relativeFilePaths: relPaths,
      );
    });
  }

  /// Permanently deletes every trashed document and folder, returning relative
  /// vault file paths of all deleted pages.
  Future<TrashPurgeOutcome> emptyTrash() async {
    return transaction<TrashPurgeOutcome>(() async {
      final List<DocumentRow> trashedDocs = await (select(
        documents,
      )..where(($DocumentsTable t) => t.deletedAtMs.isNotNull())).get();
      final List<String> docIds =
          trashedDocs.map((DocumentRow d) => d.id).toList();
      final List<String> relPaths = await _collectPagePaths(docIds);
      if (docIds.isNotEmpty) {
        await (delete(
          documents,
        )..where(($DocumentsTable t) => t.id.isIn(docIds))).go();
      }
      final List<String> deletedFolderIds = await _deleteEmptyExpiredFolders();
      return TrashPurgeOutcome(
        deletedDocumentIds: docIds,
        deletedFolderIds: deletedFolderIds,
        relativeFilePaths: relPaths,
      );
    });
  }

  Future<List<String>> _collectPagePaths(List<String> documentIds) async {
    if (documentIds.isEmpty) return const <String>[];
    final List<PageRow> rows = await (select(
      pages,
    )..where(($PagesTable t) => t.documentId.isIn(documentIds))).get();
    final List<String> paths = <String>[];
    for (final PageRow p in rows) {
      paths.add(p.originalRelPath);
      if (p.processedRelPath != null) paths.add(p.processedRelPath!);
      if (p.thumbRelPath != null) paths.add(p.thumbRelPath!);
    }
    return paths;
  }

  Future<List<String>> _deleteEmptyExpiredFolders({int? maxDeletedAtMs}) async {
    final List<FolderRow> trashedFolders = await (select(folders)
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
    final List<DocumentRow> referencingDocs = await (select(
      documents,
    )..where(($DocumentsTable t) => t.folderId.isIn(candidateIds))).get();
    final Set<String> occupiedFolderIds = referencingDocs
        .map((DocumentRow d) => d.folderId)
        .whereType<String>()
        .toSet();

    final List<String> deletable = candidateIds
        .where((String id) => !occupiedFolderIds.contains(id))
        .toList();
    if (deletable.isNotEmpty) {
      await (delete(
        folders,
      )..where(($FoldersTable t) => t.id.isIn(deletable))).go();
    }
    return deletable;
  }
}
