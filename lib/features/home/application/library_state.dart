import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import 'library_undo.dart';

/// In-memory library state holding folders, documents, and latest undo payload.
class LibraryState {
  const LibraryState({
    required this.folders,
    required this.documents,
    this.lastUndo,
    this.nextId = 1,
    this.isLoading = false,
  });

  final List<ScanFolder> folders;
  final List<ScanDocument> documents;
  final LibraryUndoAction? lastUndo;
  final int nextId;
  final bool isLoading;

  List<ScanDocument> get rootDocuments =>
      documents.where((ScanDocument d) => d.folderId == null).toList();

  List<ScanDocument> documentsInFolder(String folderId) =>
      documents.where((ScanDocument d) => d.folderId == folderId).toList();

  int folderItemCount(String folderId) =>
      documents.where((ScanDocument d) => d.folderId == folderId).length;

  ScanFolder? folderById(String folderId) {
    for (final ScanFolder folder in folders) {
      if (folder.id == folderId) return folder;
    }
    return null;
  }

  List<ScanFolder> get foldersWithDerivedCounts =>
      folders.map((f) => f.copyWith(itemCount: folderItemCount(f.id))).toList();

  LibraryState copyWith({
    List<ScanFolder>? folders,
    List<ScanDocument>? documents,
    LibraryUndoAction? lastUndo,
    bool clearUndo = false,
    int? nextId,
    bool? isLoading,
  }) {
    return LibraryState(
      folders: folders ?? this.folders,
      documents: documents ?? this.documents,
      lastUndo: clearUndo ? null : (lastUndo ?? this.lastUndo),
      nextId: nextId ?? this.nextId,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
