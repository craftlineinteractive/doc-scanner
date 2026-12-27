import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';

/// Indexed snapshot allowing exact position restoration for undone removals.
typedef IndexedDocument = ({int index, ScanDocument doc});

/// Sealed undo payload covering the most recent destructive or bulk operation.
sealed class LibraryUndoAction {
  const LibraryUndoAction();
}

/// Undo state for moving documents between folders/root.
class MoveDocumentsUndo extends LibraryUndoAction {
  const MoveDocumentsUndo({required this.previousFolderByDocId});

  final Map<String, String?> previousFolderByDocId;
}

/// Undo state for moving one or more documents to Trash.
class DeleteDocumentsUndo extends LibraryUndoAction {
  const DeleteDocumentsUndo({
    required this.removedEntries,
    required this.trashItemIds,
  });

  final List<IndexedDocument> removedEntries;
  final Set<String> trashItemIds;
}

/// Undo state for moving a folder.
class MoveFolderUndo extends LibraryUndoAction {
  const MoveFolderUndo({required this.folderId, required this.previousParent});

  final String folderId;
  final String? previousParent;
}

/// Undo state for deleting a folder and its documents into Trash.
class DeleteFolderUndo extends LibraryUndoAction {
  const DeleteFolderUndo({
    required this.folderIndex,
    required this.folder,
    required this.removedDocs,
    required this.trashItemIds,
    this.foldersInside = const <ScanFolder>[],
  });

  final int folderIndex;
  final ScanFolder folder;
  final List<ScanFolder> foldersInside;
  final List<IndexedDocument> removedDocs;
  final Set<String> trashItemIds;
}

/// Undo state for merging documents (removes merged doc and restores originals).
class MergeDocumentsUndo extends LibraryUndoAction {
  const MergeDocumentsUndo({
    required this.mergedDocId,
    required this.removedEntries,
    required this.trashItemIds,
  });

  final String mergedDocId;
  final List<IndexedDocument> removedEntries;
  final Set<String> trashItemIds;
}

/// Undo state for bulk or single-document tag assignment.
class AssignTagsUndo extends LibraryUndoAction {
  const AssignTagsUndo({required this.previousTagIdsByDocId});

  final Map<String, Set<String>> previousTagIdsByDocId;
}

/// Undo state for locking or unlocking documents.
class LockDocumentsUndo extends LibraryUndoAction {
  const LockDocumentsUndo({required this.previousLockedByDocId});

  final Map<String, bool> previousLockedByDocId;
}
