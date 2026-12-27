import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/utils/name_validator.dart';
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

  /// Folders directly inside [parentId]; null asks for the ones at the top. A
  /// folder whose parent is not there any more counts as one at the top.
  List<ScanFolder> foldersIn(String? parentId) => folders
      .where(
        (ScanFolder f) => parentId == null
            ? f.parentId == null || folderById(f.parentId!) == null
            : f.parentId == parentId,
      )
      .toList();

  /// The names a folder in [parentId] cannot have.
  Iterable<String> folderNamesIn(String? parentId, {String? except}) =>
      foldersIn(parentId)
          .where((ScanFolder f) => f.id != except)
          .map((ScanFolder f) => f.name);

  /// [folderId] and all folders below it, at any depth.
  Set<String> withFoldersInside(String folderId) {
    final Set<String> ids = <String>{folderId};
    bool grew = true;
    while (grew) {
      grew = false;
      for (final ScanFolder f in folders) {
        if (ids.contains(f.parentId) && ids.add(f.id)) grew = true;
      }
    }
    return ids;
  }

  /// From the top down to [folderId] itself.
  List<ScanFolder> folderPath(String folderId) {
    final List<ScanFolder> path = <ScanFolder>[];
    ScanFolder? at = folderById(folderId);
    while (at != null && !path.contains(at)) {
      path.insert(0, at);
      at = at.parentId == null ? null : folderById(at.parentId!);
    }
    return path;
  }

  /// "Work › Invoices" for a folder inside others.
  String folderPathLabel(String folderId) =>
      folderPath(folderId).map((ScanFolder f) => f.name).join(' › ');

  /// What one sees after opening the folder: documents and folders.
  int folderItemCount(String folderId) =>
      documents.where((ScanDocument d) => d.folderId == folderId).length +
      folders.where((ScanFolder f) => f.parentId == folderId).length;

  /// Documents in [folderId] and in all folders below it.
  int documentsBelow(String folderId) {
    final Set<String> ids = withFoldersInside(folderId);
    return documents.where((ScanDocument d) => ids.contains(d.folderId)).length;
  }

  ScanFolder? folderById(String folderId) {
    for (final ScanFolder folder in folders) {
      if (folder.id == folderId) return folder;
    }
    return null;
  }

  List<ScanFolder> get foldersWithDerivedCounts =>
      folders.map((f) => f.copyWith(itemCount: folderItemCount(f.id))).toList();

  /// The same library with [folder] in [parentId]. Refused when it would go
  /// into itself or the name is taken there.
  LibraryState withFolderMoved(ScanFolder folder, String? parentId) {
    if (parentId != null && withFoldersInside(folder.id).contains(parentId)) {
      throw const AppException(
        AppFailure.validation('A folder cannot go into itself'),
      );
    }
    final String key = normalizeNameKey(folder.name);
    if (folderNamesIn(parentId).any((String n) => normalizeNameKey(n) == key)) {
      throw const AppException(
        AppFailure.validation('There is already a folder with this name'),
      );
    }
    return copyWith(
      folders: <ScanFolder>[
        for (final ScanFolder f in folders)
          f.id == folder.id
              ? f.copyWith(parentId: parentId, clearParentId: parentId == null)
              : f,
      ],
      lastUndo: MoveFolderUndo(
        folderId: folder.id,
        previousParent: folder.parentId,
      ),
    );
  }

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
