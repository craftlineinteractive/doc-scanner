import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../trash/domain/trash_item.dart';
import 'library_state.dart';
import 'library_undo.dart';

/// Pure helper constructing [TrashItem]s for removed [ScanDocument]s.
List<TrashItem> buildTrashItemsForDocs(
  List<IndexedDocument> entries, {
  required List<ScanFolder> folders,
  required int startCounter,
}) {
  final Set<String> folderIds = folders.map((f) => f.id).toSet();
  int counter = startCounter;
  return entries.map((IndexedDocument entry) {
    final TrashItem item = TrashItem(
      id: 'lib_doc_${entry.doc.id}_$counter',
      title: entry.doc.title,
      pageCount: entry.doc.pageCount,
      typeBadge: 'A4 PDF',
      deletedLabel: 'Deleted just now',
      shortDeletedLabel: 'Just now',
      daysLeft: 30,
      originalFolderMissing:
          entry.doc.folderId != null &&
          !folderIds.contains(entry.doc.folderId),
      variant: entry.doc.thumbnailVariant,
      sourceDocument: entry.doc,
    );
    counter++;
    return item;
  }).toList();
}

/// Inserts [entries] back into [baseDocs] at their original indices cleanly.
List<ScanDocument> reinsertIndexedDocs(
  List<ScanDocument> baseDocs,
  List<IndexedDocument> entries,
) {
  final List<ScanDocument> nextDocs = List<ScanDocument>.from(baseDocs);
  final List<IndexedDocument> sorted = List<IndexedDocument>.from(entries)
    ..sort((a, b) => a.index.compareTo(b.index));
  for (final IndexedDocument entry in sorted) {
    if (nextDocs.any((d) => d.id == entry.doc.id)) continue;
    final int pos = entry.index.clamp(0, nextDocs.length);
    nextDocs.insert(pos, entry.doc);
  }
  return nextDocs;
}

/// Pure helper computing merged document state + optional trash items.
({LibraryState state, List<TrashItem> trashItems, ScanDocument merged})?
computeMergeState(
  LibraryState current,
  List<String> orderedIds, {
  required String name,
  required bool keepOriginals,
  String? mergedDocId,
  DateTime? now,
}) {
  final Map<String, ScanDocument> byId = <String, ScanDocument>{
    for (final d in current.documents) d.id: d,
  };
  final List<ScanDocument> ordered = <ScanDocument>[
    for (final id in orderedIds) ?byId[id],
  ];
  if (ordered.length < 2) return null;

  final int totalPages = ordered.fold<int>(0, (s, d) => s + d.pageCount);
  final double totalMb = double.parse(
    ordered.fold<double>(0, (s, d) => s + d.sizeMb).toStringAsFixed(1),
  );
  final ScanDocument merged = ScanDocument(
    id: mergedDocId ?? 'doc_merged_${current.nextId}',
    title: name.trim(),
    modifiedAt: now ?? ScanDocument.mockToday,
    pageCount: totalPages,
    sizeMb: totalMb,
    thumbnailVariant: ordered.first.thumbnailVariant,
    folderId: null,
  );
  final Set<String> idSet = ordered.map((d) => d.id).toSet();
  final List<IndexedDocument> removed = <IndexedDocument>[];
  final List<ScanDocument> nextDocs = <ScanDocument>[merged];
  for (int i = 0; i < current.documents.length; i++) {
    final ScanDocument doc = current.documents[i];
    if (!keepOriginals && idSet.contains(doc.id)) {
      removed.add((index: i, doc: doc));
    } else {
      nextDocs.add(doc);
    }
  }

  int nextCounter = current.nextId + 1;
  final List<TrashItem> trashItems = removed.isNotEmpty
      ? buildTrashItemsForDocs(
          removed,
          folders: current.folders,
          startCounter: nextCounter,
        )
      : const <TrashItem>[];
  nextCounter += trashItems.length;

  return (
    state: current.copyWith(
      documents: nextDocs,
      lastUndo: MergeDocumentsUndo(
        mergedDocId: merged.id,
        removedEntries: removed,
        trashItemIds: trashItems.map((t) => t.id).toSet(),
      ),
      nextId: nextCounter,
    ),
    trashItems: trashItems,
    merged: merged,
  );
}

/// Applies [action] reversal to [current] and returns any Trash IDs to delete.
({LibraryState state, Set<String> trashIdsToRemove}) computeUndoState(
  LibraryState current,
  LibraryUndoAction action,
) {
  switch (action) {
    case MoveDocumentsUndo():
      return (
        state: current.copyWith(
          documents: current.documents.map((d) {
            if (!action.previousFolderByDocId.containsKey(d.id)) return d;
            final String? oldFolder = action.previousFolderByDocId[d.id];
            return d.copyWith(
              folderId: oldFolder,
              clearFolderId: oldFolder == null,
            );
          }).toList(),
          clearUndo: true,
        ),
        trashIdsToRemove: const <String>{},
      );
    case MoveFolderUndo():
      return (
        state: current.copyWith(
          folders: <ScanFolder>[
            for (final ScanFolder f in current.folders)
              f.id == action.folderId
                  ? f.copyWith(
                      parentId: action.previousParent,
                      clearParentId: action.previousParent == null,
                    )
                  : f,
          ],
          clearUndo: true,
        ),
        trashIdsToRemove: const <String>{},
      );
    case AssignTagsUndo():
      return (
        state: current.copyWith(
          documents: current.documents.map((d) {
            if (!action.previousTagIdsByDocId.containsKey(d.id)) return d;
            return d.copyWith(tagIds: action.previousTagIdsByDocId[d.id]);
          }).toList(),
          clearUndo: true,
        ),
        trashIdsToRemove: const <String>{},
      );
    case LockDocumentsUndo():
      return (
        state: current.copyWith(
          documents: current.documents.map((d) {
            if (!action.previousLockedByDocId.containsKey(d.id)) return d;
            return d.copyWith(isLocked: action.previousLockedByDocId[d.id]);
          }).toList(),
          clearUndo: true,
        ),
        trashIdsToRemove: const <String>{},
      );
    case DeleteDocumentsUndo():
      return (
        state: current.copyWith(
          documents: reinsertIndexedDocs(
            current.documents,
            action.removedEntries,
          ),
          clearUndo: true,
        ),
        trashIdsToRemove: action.trashItemIds,
      );
    case DeleteFolderUndo():
      final List<ScanFolder> nextFolders = List<ScanFolder>.from(
        current.folders,
      );
      nextFolders.insert(
        action.folderIndex.clamp(0, nextFolders.length),
        action.folder,
      );
      nextFolders.addAll(action.foldersInside);
      return (
        state: current.copyWith(
          folders: nextFolders,
          documents: reinsertIndexedDocs(current.documents, action.removedDocs),
          clearUndo: true,
        ),
        trashIdsToRemove: action.trashItemIds,
      );
    case MergeDocumentsUndo():
      final List<ScanDocument> withoutMerged = current.documents
          .where((d) => d.id != action.mergedDocId)
          .toList();
      return (
        state: current.copyWith(
          documents: reinsertIndexedDocs(withoutMerged, action.removedEntries),
          clearUndo: true,
        ),
        trashIdsToRemove: action.trashItemIds,
      );
  }
}

/// Applies trashed library restores back into [folders] and [documents].
({List<ScanFolder> folders, List<ScanDocument> documents})
applyTrashRestoreToLibrary({
  required List<ScanFolder> currentFolders,
  required List<ScanDocument> currentDocs,
  required List<TrashItem> restoredItems,
}) {
  final List<ScanFolder> nextFolders = List<ScanFolder>.from(currentFolders);
  final List<ScanDocument> nextDocs = List<ScanDocument>.from(currentDocs);

  for (final TrashItem item in restoredItems) {
    if (item.sourceFolder != null) {
      final ScanFolder folder = item.sourceFolder!;
      if (!nextFolders.any((f) => f.id == folder.id)) {
        final bool hasParent = nextFolders.any((f) => f.id == folder.parentId);
        nextFolders.add(hasParent ? folder : folder.copyWith(clearParentId: true));
        nextFolders.addAll(item.sourceFoldersInside ?? const <ScanFolder>[]);
      }
      for (final ScanDocument doc in item.sourceFolderDocuments ?? const []) {
        if (!nextDocs.any((d) => d.id == doc.id)) {
          nextDocs.add(doc);
        }
      }
    } else if (item.sourceDocument != null) {
      final ScanDocument doc = item.sourceDocument!;
      if (nextDocs.any((d) => d.id == doc.id)) continue;
      final bool folderExists =
          doc.folderId != null && nextFolders.any((f) => f.id == doc.folderId);
      nextDocs.insert(
        0,
        folderExists ? doc : doc.copyWith(clearFolderId: true),
      );
    }
  }
  return (folders: nextFolders, documents: nextDocs);
}
