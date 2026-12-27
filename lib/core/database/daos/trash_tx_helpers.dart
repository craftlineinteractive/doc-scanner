import 'package:drift/drift.dart';

import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import 'documents_helpers.dart';
import 'trash_dao_helper.dart';

/// Restores trashed [documentIds], falling back to root when parent missing/trashed.
Future<TrashRestoreOutcome> restoreTrashedDocumentsInTx(
  AppDatabase db,
  List<String> documentIds,
  int ts,
) async {
  if (documentIds.isEmpty) {
    return const TrashRestoreOutcome(
      restoredIds: <String>[],
      restoredToRootIds: <String>[],
    );
  }
  return db.transaction<TrashRestoreOutcome>(() async {
    final List<DocumentRow> trashedDocs = await (db.select(db.documents)
          ..where(($DocumentsTable t) => t.id.isIn(documentIds) & t.deletedAtMs.isNotNull()))
        .get();
    if (trashedDocs.isEmpty) {
      return const TrashRestoreOutcome(
        restoredIds: <String>[],
        restoredToRootIds: <String>[],
      );
    }

    final Set<String> activeFolderIds =
        (await (db.select(db.folders)..where(($FoldersTable t) => t.deletedAtMs.isNull())).get())
            .map((FolderRow f) => f.id)
            .toSet();

    final List<String> restoredIds = <String>[];
    final List<String> restoredToRootIds = <String>[];

    for (final DocumentRow doc in trashedDocs) {
      final bool parentActive = doc.folderId == null || activeFolderIds.contains(doc.folderId);
      final String? destFolderId = parentActive ? doc.folderId : null;
      if (!parentActive) restoredToRootIds.add(doc.id);

      final List<DocumentRow> siblings = await (db.select(db.documents)
            ..where(
              ($DocumentsTable t) =>
                  folderScopePredicate(t, destFolderId) & t.deletedAtMs.isNull(),
            ))
          .get();
      final Set<String> occupied = siblings.map((DocumentRow d) => d.titleKey).toSet();
      final String finalTitle = occupied.contains(doc.titleKey)
          ? pickUniqueCopyTitle(doc.title, occupied)
          : doc.title;

      await (db.update(db.documents)..where(($DocumentsTable t) => t.id.equals(doc.id))).write(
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

/// All-or-nothing hard delete of explicitly trashed documents.
Future<HardDeleteResult> hardDeleteDocumentsInTx(
  AppDatabase db,
  List<String> ids,
) async {
  final Set<String> targetSet = ids.toSet();
  if (targetSet.isEmpty) return HardDeleteOk.empty;

  return db.transaction<HardDeleteResult>(() async {
    final List<DocumentRow> rows = await (db.select(
      db.documents,
    )..where(($DocumentsTable t) => t.id.isIn(targetSet))).get();
    if (rows.length != targetSet.length) {
      return const HardDeleteRefused(HardDeleteRefusalReason.missingItem);
    }
    if (rows.any((DocumentRow d) => d.deletedAtMs == null)) {
      return const HardDeleteRefused(HardDeleteRefusalReason.activeItem);
    }
    final List<String> docList = targetSet.toList();
    final List<String> relPaths = await collectDeduplicatedPagePaths(db, docList);
    await (db.delete(db.documents)..where(($DocumentsTable t) => t.id.isIn(docList))).go();
    return HardDeleteOk(
      deletedFolderIds: const <String>[],
      deletedDocumentIds: docList,
      relativePathsToDelete: relPaths,
    );
  });
}

/// All-or-nothing hard delete of trashed folders and their soft-deleted docs.
Future<HardDeleteResult> hardDeleteFoldersInTx(
  AppDatabase db,
  List<String> folderIds,
) async {
  final Set<String> targetSet = folderIds.toSet();
  if (targetSet.isEmpty) return HardDeleteOk.empty;

  return db.transaction<HardDeleteResult>(() async {
    final List<FolderRow> folderRows = await (db.select(
      db.folders,
    )..where(($FoldersTable t) => t.id.isIn(targetSet))).get();
    if (folderRows.length != targetSet.length) {
      return const HardDeleteRefused(HardDeleteRefusalReason.missingItem);
    }
    if (folderRows.any((FolderRow f) => f.deletedAtMs == null)) {
      return const HardDeleteRefused(HardDeleteRefusalReason.activeItem);
    }

    // Folders that went to the Trash inside these go with them.
    final List<FolderRow> inside = await (db.select(
      db.folders,
    )..where(($FoldersTable t) => t.deletedWithFolderId.isIn(targetSet))).get();
    targetSet.addAll(inside.map((FolderRow f) => f.id));

    final List<DocumentRow> childDocs = await (db.select(db.documents)
          ..where(
            ($DocumentsTable t) =>
                t.deletedWithFolderId.isIn(targetSet) | t.folderId.isIn(targetSet),
          ))
        .get();
    if (childDocs.any((DocumentRow d) => d.deletedAtMs == null)) {
      return const HardDeleteRefused(HardDeleteRefusalReason.activeItem);
    }

    // A document that was deleted on its own is still listed on its own.
    final List<String> docList = <String>[
      for (final DocumentRow d in childDocs)
        if (targetSet.contains(d.deletedWithFolderId)) d.id,
    ];
    final List<String> relPaths = await collectDeduplicatedPagePaths(db, docList);
    if (docList.isNotEmpty) {
      await (db.delete(db.documents)..where(($DocumentsTable t) => t.id.isIn(docList))).go();
    }
    final List<String> foldersList = targetSet.toList();
    await (db.delete(db.folders)..where(($FoldersTable t) => t.id.isIn(foldersList))).go();
    return HardDeleteOk(
      deletedFolderIds: foldersList,
      deletedDocumentIds: docList,
      relativePathsToDelete: relPaths,
    );
  });
}

/// Counts documents eligible for purge at or before [cutoffMs].
Future<int> countExpiredDocs(AppDatabase db, int cutoffMs) async {
  final Expression<int> cnt = db.documents.id.count();
  final TypedResult row = await (db.selectOnly(db.documents)
        ..addColumns(<Expression<Object>>[cnt])
        ..where(
          db.documents.deletedAtMs.isNotNull() &
              db.documents.deletedAtMs.isSmallerOrEqualValue(cutoffMs),
        ))
      .getSingle();
  return row.read(cnt) ?? 0;
}

/// Counts non-empty/expired folders & docs and sums bytes in Trash.
Future<TrashCountsSnapshot> queryTrashCountsAndBytes(AppDatabase db) async {
  final Expression<int> folderCnt = db.folders.id.count();
  final TypedResult fRow = await (db.selectOnly(db.folders)
        ..addColumns(<Expression<Object>>[folderCnt])
        ..where(
          db.folders.deletedAtMs.isNotNull() &
              db.folders.deletedWithFolderId.isNull(),
        ))
      .getSingle();

  final Expression<int> docCnt = db.documents.id.count();
  final Expression<int> docBytes = db.documents.sizeBytes.sum();
  final TypedResult dRow = await (db.selectOnly(db.documents)
        ..addColumns(<Expression<Object>>[docCnt, docBytes])
        ..where(db.documents.deletedAtMs.isNotNull()))
      .getSingle();

  return TrashCountsSnapshot(
    folderCount: fRow.read(folderCnt) ?? 0,
    documentCount: dRow.read(docCnt) ?? 0,
    totalBytes: dRow.read(docBytes) ?? 0,
  );
}

/// Largest stored timestamp across `documents`, `folders`, and `tags` (0 if empty).
Future<int> queryMaxKnownTimestampMs(AppDatabase db) async {
  final List<int> vals = <int>[
    (await (db.selectOnly(db.documents)
              ..addColumns(<Expression<Object>>[db.documents.createdAtMs.max()]))
            .getSingle())
        .read(db.documents.createdAtMs.max()) ??
        0,
    (await (db.selectOnly(db.documents)
              ..addColumns(<Expression<Object>>[db.documents.modifiedAtMs.max()]))
            .getSingle())
        .read(db.documents.modifiedAtMs.max()) ??
        0,
    (await (db.selectOnly(db.documents)
              ..addColumns(<Expression<Object>>[db.documents.deletedAtMs.max()]))
            .getSingle())
        .read(db.documents.deletedAtMs.max()) ??
        0,
    (await (db.selectOnly(db.folders)
              ..addColumns(<Expression<Object>>[db.folders.createdAtMs.max()]))
            .getSingle())
        .read(db.folders.createdAtMs.max()) ??
        0,
    (await (db.selectOnly(db.folders)
              ..addColumns(<Expression<Object>>[db.folders.deletedAtMs.max()]))
            .getSingle())
        .read(db.folders.deletedAtMs.max()) ??
        0,
    (await (db.selectOnly(db.tags)
              ..addColumns(<Expression<Object>>[db.tags.createdAtMs.max()]))
            .getSingle())
        .read(db.tags.createdAtMs.max()) ??
        0,
  ];
  int maxVal = 0;
  for (final int v in vals) {
    if (v > maxVal) maxVal = v;
  }
  return maxVal;
}
