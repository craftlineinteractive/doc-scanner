import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../import_export/domain/import_rules.dart';
import '../../trash/domain/trash_item.dart';
import 'home_documents.dart';
import 'library_types.dart';
import 'sort_option.dart';

/// Persistent or in-memory contract for folders, documents, and pages.
abstract class LibraryRepository {
  /// True when duplicate/merge perform multi-file copies and should display an
  /// async progress dialog before confirming completion.
  bool get runsHeavyOpsAsync;

  // ---------------------------------------------------------------------------
  // Live observation streams & synchronous snapshot (when available)
  // ---------------------------------------------------------------------------

  Stream<List<ScanFolder>> watchFolders();
  Stream<List<ScanDocument>> watchDocuments();
  Stream<HomeDocumentsPage> watchHomeDocuments(HomeDocumentsQuery query);
  Stream<int> watchTotalActiveSizeBytes();
  Stream<int> watchTotalTrashedSizeBytes();

  // ---------------------------------------------------------------------------
  // Reads & queries
  // ---------------------------------------------------------------------------

  Future<List<ScanFolder>> listFolders();
  Future<ScanFolder?> getFolder(String folderId);
  Future<List<ScanDocument>> listDocuments({
    String? folderId,
    bool rootOnly = false,
    SortOption sortOption = SortOption.dateNewest,
    bool onlyFavourites = false,
    int? limit,
    int offset = 0,
  });
  Future<ScanDocument?> getDocument(String documentId);
  Future<List<LibraryPageRecord>> listPages(String documentId);
  Future<int> totalActiveSizeBytes();
  Future<int> totalTrashedSizeBytes();

  // ---------------------------------------------------------------------------
  // Folder mutations
  // ---------------------------------------------------------------------------

  Future<ScanFolder> createFolder({
    String? id,
    required String name,
    required String categoryColorKey,
    required String iconKey,
    String? parentId,
  });
  Future<void> renameFolder(String folderId, String newName);
  Future<void> updateFolderStyle(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required String iconKey,
  });
  /// Into [parentId], or to the top. Never into itself or a folder inside it.
  Future<void> moveFolder(String folderId, String? parentId);
  Future<int> softDeleteFolder(String folderId);
  Future<LibraryRestoreResult> restoreFolder(String folderId);

  // ---------------------------------------------------------------------------
  // Document mutations & heavy file ops
  // ---------------------------------------------------------------------------

  Future<LibraryMoveResult> moveDocuments(
    Set<String> ids,
    String? targetFolderId,
  );
  Future<void> renameDocument(String documentId, String newTitle);
  Future<bool> toggleFavourite(Set<String> ids);
  Future<void> setLocked(Set<String> ids, bool locked);
  Future<void> markOpened(String documentId);
  Future<int> softDeleteDocuments(Set<String> ids);
  Future<LibraryRestoreResult> restoreDocuments(Set<String> ids);

  Future<List<ScanDocument>> duplicateDocuments(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
    CancellationToken? cancelToken,
  });

  Future<ScanDocument?> mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  });

  Future<ScanDocument> createDocumentFromPageFiles({
    String? id,
    required String title,
    String? folderId,
    required List<LibraryPageInput> pages,
    bool isFavorite = false,
    bool isLocked = false,
  });

  /// Puts [pages] behind the last page of a document, all or none of them.
  /// Throws `notFound` when it is gone or in the Trash.
  Future<ScanDocument> addPages(
    String documentId,
    List<LibraryPageInput> pages,
  );

  Future<void> addImportedDocuments(List<AcceptedImport> items);

  // ---------------------------------------------------------------------------
  // Undo & in-memory / session helpers
  // ---------------------------------------------------------------------------

  Future<bool> undoLast();
  String? assignTags(Set<String> docIds, LibraryTagSelection desired);
  Future<String?> assignTagsAsync(
    Set<String> docIds,
    LibraryTagSelection desired,
  );
  Set<String> removeTagFromAll(String tagId);
  void restoreTagOnDocs(String tagId, Set<String> docIds);

  /// Trash restore/revert hooks used only by the in-memory Trash store.
  void restoreFromTrash(List<TrashItem> items);
  void revertTrashRestore(List<TrashItem> items);

  Future<void> dispose();
}

/// Synchronous fast-path extension implemented only by the in-memory
/// repository so demo and legacy widget tests retain zero-frame updates
/// without importing `data/` from `application/`.
abstract class SyncLibraryRepository implements LibraryRepository {
  LibrarySyncSnapshot get currentSnapshot;

  ScanFolder createFolderSync({
    String? id,
    required String name,
    required String categoryColorKey,
    required String iconKey,
    String? parentId,
  });

  void moveFolderSync(String folderId, String? parentId);

  void renameFolderSync(String folderId, String newName);

  void updateFolderStyleSync(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required String iconKey,
  });

  int softDeleteFolderSync(String folderId);
  LibraryMoveResult moveDocumentsSync(Set<String> ids, String? targetFolderId);
  void renameDocumentSync(String documentId, String newTitle);
  bool toggleFavouriteSync(Set<String> ids);
  void setLockedSync(Set<String> ids, bool locked);
  int softDeleteDocumentsSync(Set<String> ids);

  List<ScanDocument> duplicateDocumentsSync(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
  });

  ScanDocument? mergeDocumentsSync(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
  });

  void addImportedDocumentsSync(List<AcceptedImport> items);
  bool undoLastSync();
}
