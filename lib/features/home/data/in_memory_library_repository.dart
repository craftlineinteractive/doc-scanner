import 'dart:async';
import 'dart:math' as math;

import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/theme/folder_style_tokens.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/name_validator.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../import_export/domain/import_rules.dart';
import '../../pdf_tools/domain/pdf_tools_repository.dart';
import '../../tags/domain/tag_rules.dart';
import '../../trash/domain/trash_item.dart';
import '../application/library_mutations.dart';
import '../application/library_state.dart';
import '../domain/home_repository.dart';
import '../domain/library_repository.dart';
import '../domain/library_types.dart';
import '../domain/library_undo.dart';
import '../domain/sort_option.dart';
import 'in_memory_home_repository.dart';
import '../domain/home_documents.dart';

/// In-memory [LibraryRepository] preserving identical Phase 1 demo, test, and
/// fallback behavior (`runsHeavyOpsAsync == false`).
class InMemoryLibraryRepository implements SyncLibraryRepository {
  InMemoryLibraryRepository({
    HomeRepository homeRepository = const InMemoryHomeRepository(),
    Map<String, Set<String>> initialDocTags = const <String, Set<String>>{},
    AppClock? clock,
    this.onAddTrashItems,
    this.onRemoveTrashItems,
  }) : _clock = clock ?? _defaultMockClock {
    final List<ScanDocument> allDocs = <ScanDocument>[
      ...homeRepository.documents(),
      ...homeRepository.folderDocuments(),
    ].map((ScanDocument doc) {
      final Set<String>? tags = initialDocTags[doc.id];
      return tags == null ? doc : doc.copyWith(tagIds: tags);
    }).toList();
    _state = LibraryState(
      folders: homeRepository.folders(),
      documents: allDocs,
    );
  }

  static DateTime _defaultMockClock() => ScanDocument.mockToday;

  final AppClock _clock;
  final void Function(List<TrashItem>)? onAddTrashItems;
  final void Function(Set<String>)? onRemoveTrashItems;

  late LibraryState _state;
  final Map<String, List<LibraryPageRecord>> _pagesByDoc =
      <String, List<LibraryPageRecord>>{};
  final StreamController<List<ScanFolder>> _foldersController =
      StreamController<List<ScanFolder>>.broadcast();
  final StreamController<List<ScanDocument>> _docsController =
      StreamController<List<ScanDocument>>.broadcast();
  final StreamController<int> _activeBytesController =
      StreamController<int>.broadcast();
  bool _disposed = false;

  LibraryState get currentState => _state;

  @override
  LibrarySyncSnapshot get currentSnapshot => (
    folders: _state.foldersWithDerivedCounts,
    documents: List<ScanDocument>.unmodifiable(_state.documents),
    lastUndo: _state.lastUndo,
    nextId: _state.nextId,
  );

  @override
  bool get runsHeavyOpsAsync => false;

  DateTime _nowTimestamp() => _clock();

  int _totalActiveBytes() => _state.documents.fold<int>(
    0,
    (int sum, ScanDocument d) =>
        sum + (d.sizeBytesExact ?? (d.sizeMb * 1024 * 1024).round()),
  );

  void _emit() {
    if (_disposed) return;
    _foldersController.add(_state.foldersWithDerivedCounts);
    _docsController.add(List<ScanDocument>.unmodifiable(_state.documents));
    _activeBytesController.add(_totalActiveBytes());
  }

  @override
  Stream<List<ScanFolder>> watchFolders() => _foldersController.stream;

  @override
  Stream<List<ScanDocument>> watchDocuments() => _docsController.stream;

  @override
  Stream<HomeDocumentsPage> watchHomeDocuments(HomeDocumentsQuery query) async* {
    yield HomeDocumentsPage.fromAll(_state.documents, query);
    yield* watchDocuments().map(
      (List<ScanDocument> docs) => HomeDocumentsPage.fromAll(docs, query),
    );
  }

  @override
  Stream<int> watchTotalActiveSizeBytes() => _activeBytesController.stream;

  @override
  Stream<int> watchTotalTrashedSizeBytes() => Stream<int>.value(0);

  @override
  Future<List<ScanFolder>> listFolders() async =>
      _state.foldersWithDerivedCounts;

  @override
  Future<ScanFolder?> getFolder(String folderId) async =>
      _state.folderById(folderId)?.copyWith(
        itemCount: _state.folderItemCount(folderId),
      );

  @override
  Future<List<ScanDocument>> listDocuments({
    String? folderId,
    bool rootOnly = false,
    SortOption sortOption = SortOption.dateNewest,
    bool onlyFavourites = false,
    int? limit,
    int offset = 0,
  }) async {
    Iterable<ScanDocument> items = _state.documents;
    if (rootOnly) {
      items = items.where((ScanDocument d) => d.folderId == null);
    } else if (folderId != null) {
      items = items.where((ScanDocument d) => d.folderId == folderId);
    }
    if (onlyFavourites) {
      items = items.where((ScanDocument d) => d.isFavorite);
    }
    final List<ScanDocument> sorted = sortDocuments(items.toList(), sortOption);
    if (offset >= sorted.length) return const <ScanDocument>[];
    final int end = limit == null
        ? sorted.length
        : math.min(sorted.length, offset + limit);
    return sorted.sublist(offset, end);
  }

  @override
  Future<ScanDocument?> getDocument(String documentId) async {
    for (final ScanDocument d in _state.documents) {
      if (d.id == documentId) return d;
    }
    return null;
  }

  @override
  Future<List<LibraryPageRecord>> listPages(String documentId) async =>
      List<LibraryPageRecord>.unmodifiable(
        _pagesByDoc[documentId] ?? const <LibraryPageRecord>[],
      );

  @override
  Future<int> totalActiveSizeBytes() async => _totalActiveBytes();

  @override
  Future<int> totalTrashedSizeBytes() async => 0;

  @override
  Future<ScanFolder> createFolder({
    String? id,
    required String name,
    required String categoryColorKey,
    required String iconKey,
    String? parentId,
  }) async => createFolderSync(
    id: id,
    name: name,
    categoryColorKey: categoryColorKey,
    iconKey: iconKey,
    parentId: parentId,
  );

  @override
  ScanFolder createFolderSync({
    String? id,
    required String name,
    required String categoryColorKey,
    required String iconKey,
    String? parentId,
  }) {
    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
      existingNames: _state.folderNamesIn(parentId),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    final ScanFolder created = ScanFolder(
      id: id ?? 'folder_custom_${_state.nextId}',
      name: validation.trimmed,
      itemCount: 0,
      lastModified: _nowTimestamp(),
      categoryColorKey: categoryColorKey,
      icon: FolderStyleTokens.iconForKey(iconKey),
      parentId: parentId,
    );
    _state = _state.copyWith(
      folders: <ScanFolder>[..._state.folders, created],
      nextId: _state.nextId + 1,
    );
    _emit();
    return created;
  }

  @override
  Future<void> renameFolder(String folderId, String newName) async =>
      renameFolderSync(folderId, newName);

  @override
  void renameFolderSync(String folderId, String newName) {
    final ScanFolder? existing = _state.folderById(folderId);
    if (existing == null) throw const AppException(AppFailure.notFound());
    final NameValidationResult validation = NameValidator.validateFolderName(
      newName,
      existingNames: _state.folderNamesIn(
        existing.parentId,
        except: folderId,
      ),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    _state = _state.copyWith(
      folders: _state.folders
          .map(
            (ScanFolder f) => f.id == folderId
                ? f.copyWith(name: validation.trimmed)
                : f,
          )
          .toList(),
    );
    _emit();
  }

  @override
  Future<void> updateFolderStyle(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required String iconKey,
  }) async => updateFolderStyleSync(
    folderId,
    name: name,
    categoryColorKey: categoryColorKey,
    iconKey: iconKey,
  );

  @override
  void updateFolderStyleSync(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required String iconKey,
  }) {
    final ScanFolder? existing = _state.folderById(folderId);
    if (existing == null) throw const AppException(AppFailure.notFound());
    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
      existingNames: _state.folderNamesIn(
        existing.parentId,
        except: folderId,
      ),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    _state = _state.copyWith(
      folders: _state.folders
          .map(
            (ScanFolder f) => f.id == folderId
                ? f.copyWith(
                    name: validation.trimmed,
                    categoryColorKey: categoryColorKey,
                    icon: FolderStyleTokens.iconForKey(iconKey),
                  )
                : f,
          )
          .toList(),
    );
    _emit();
  }

  @override
  Future<void> moveFolder(String folderId, String? parentId) async =>
      moveFolderSync(folderId, parentId);

  @override
  void moveFolderSync(String folderId, String? parentId) {
    final ScanFolder? existing = _state.folderById(folderId);
    if (existing == null) throw const AppException(AppFailure.notFound());
    if (existing.parentId == parentId) return;
    _state = _state.withFolderMoved(existing, parentId);
    _emit();
  }

  @override
  Future<int> softDeleteFolder(String folderId) async =>
      softDeleteFolderSync(folderId);

  @override
  int softDeleteFolderSync(String folderId) {
    final int idx = _state.folders.indexWhere(
      (ScanFolder f) => f.id == folderId,
    );
    if (idx == -1) return 0;
    final ScanFolder folder = _state.folders[idx];
    final Set<String> ids = _state.withFoldersInside(folderId);
    final List<ScanFolder> inside = _state.folders
        .where((ScanFolder f) => f.id != folderId && ids.contains(f.id))
        .toList();
    final List<IndexedDocument> removedDocs = <IndexedDocument>[];
    final List<ScanDocument> remaining = <ScanDocument>[];
    for (int i = 0; i < _state.documents.length; i++) {
      final ScanDocument doc = _state.documents[i];
      if (ids.contains(doc.folderId)) {
        removedDocs.add((index: i, doc: doc));
      } else {
        remaining.add(doc);
      }
    }
    final TrashItem trashFolder = TrashItem(
      id: 'lib_folder_${folder.id}_${_state.nextId}',
      title: folder.name,
      isFolder: true,
      itemCount: removedDocs.length,
      folderCount: inside.length,
      typeBadge: 'FOLDER',
      deletedLabel: 'Deleted just now',
      shortDeletedLabel: 'Just now',
      daysLeft: 30,
      sourceFolder: folder,
      sourceFoldersInside: inside,
      sourceFolderDocuments: removedDocs.map((e) => e.doc).toList(),
    );
    onAddTrashItems?.call(<TrashItem>[trashFolder]);
    _state = _state.copyWith(
      folders: _state.folders
          .where((ScanFolder f) => !ids.contains(f.id))
          .toList(),
      documents: remaining,
      lastUndo: DeleteFolderUndo(
        folderIndex: idx,
        folder: folder,
        foldersInside: inside,
        removedDocs: removedDocs,
        trashItemIds: <String>{trashFolder.id},
      ),
      nextId: _state.nextId + 1,
    );
    _emit();
    return removedDocs.length;
  }

  @override
  Future<LibraryRestoreResult> restoreFolder(String folderId) async {
    return const LibraryRestoreResult(restoredIds: <String>[]);
  }

  @override
  Future<LibraryMoveResult> moveDocuments(
    Set<String> ids,
    String? targetFolderId,
  ) async => moveDocumentsSync(ids, targetFolderId);

  @override
  LibraryMoveResult moveDocumentsSync(Set<String> ids, String? targetFolderId) {
    if (ids.isEmpty) {
      return const LibraryMoveResult(
        movedIds: <String>[],
        skippedClashIds: <String>[],
      );
    }
    final Set<String> occupied = _state.documents
        .where(
          (ScanDocument d) =>
              d.folderId == targetFolderId && !ids.contains(d.id),
        )
        .map((ScanDocument d) => normalizeNameKey(d.title))
        .toSet();
    final List<String> movedIds = <String>[];
    final List<String> skippedIds = <String>[];
    final Map<String, String?> prevMap = <String, String?>{};
    final List<ScanDocument> nextDocs = _state.documents.map((ScanDocument doc) {
      if (!ids.contains(doc.id)) return doc;
      if (doc.folderId == targetFolderId) {
        movedIds.add(doc.id);
        return doc;
      }
      final String key = normalizeNameKey(doc.title);
      if (occupied.contains(key)) {
        skippedIds.add(doc.id);
        return doc;
      }
      occupied.add(key);
      movedIds.add(doc.id);
      prevMap[doc.id] = doc.folderId;
      return doc.copyWith(
        folderId: targetFolderId,
        clearFolderId: targetFolderId == null,
      );
    }).toList();
    if (prevMap.isNotEmpty) {
      _state = _state.copyWith(
        documents: nextDocs,
        lastUndo: MoveDocumentsUndo(previousFolderByDocId: prevMap),
      );
      _emit();
    }
    return LibraryMoveResult(movedIds: movedIds, skippedClashIds: skippedIds);
  }

  @override
  Future<void> renameDocument(String documentId, String newTitle) async =>
      renameDocumentSync(documentId, newTitle);

  @override
  void renameDocumentSync(String documentId, String newTitle) {
    final ScanDocument? existing = _state.documents
        .where((ScanDocument d) => d.id == documentId)
        .firstOrNull;
    if (existing == null) throw const AppException(AppFailure.notFound());
    final NameValidationResult validation = NameValidator.validateDocumentName(
      newTitle,
      existingNames: _state.documents
          .where(
            (ScanDocument d) =>
                d.folderId == existing.folderId && d.id != documentId,
          )
          .map((ScanDocument d) => d.title),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    _state = _state.copyWith(
      documents: _state.documents
          .map(
            (ScanDocument d) => d.id == documentId
                ? d.copyWith(title: validation.trimmed)
                : d,
          )
          .toList(),
    );
    _emit();
  }

  @override
  Future<bool> toggleFavourite(Set<String> ids) async =>
      toggleFavouriteSync(ids);

  @override
  bool toggleFavouriteSync(Set<String> ids) {
    if (ids.isEmpty) return false;
    final List<ScanDocument> targets =
        _state.documents.where((ScanDocument d) => ids.contains(d.id)).toList();
    final bool nextVal =
        targets.isNotEmpty && !targets.every((ScanDocument d) => d.isFavorite);
    _state = _state.copyWith(
      documents: _state.documents
          .map(
            (ScanDocument d) =>
                ids.contains(d.id) ? d.copyWith(isFavorite: nextVal) : d,
          )
          .toList(),
    );
    _emit();
    return nextVal;
  }

  @override
  Future<void> setLocked(Set<String> ids, bool locked) async =>
      setLockedSync(ids, locked);

  @override
  void setLockedSync(Set<String> ids, bool locked) {
    if (ids.isEmpty) return;
    final Map<String, bool> previous = <String, bool>{};
    final List<ScanDocument> nextDocs = _state.documents.map((ScanDocument d) {
      if (!ids.contains(d.id)) return d;
      previous[d.id] = d.isLocked;
      return d.copyWith(isLocked: locked);
    }).toList();
    if (previous.isEmpty) return;
    _state = _state.copyWith(
      documents: nextDocs,
      lastUndo: LockDocumentsUndo(previousLockedByDocId: previous),
    );
    _emit();
  }

  @override
  Future<void> markOpened(String documentId) async {
    final DateTime now = _clock();
    _state = _state.copyWith(
      documents: _state.documents
          .map(
            (ScanDocument d) =>
                d.id == documentId ? d.copyWith(lastOpenedAt: now) : d,
          )
          .toList(),
    );
    _emit();
  }

  @override
  Future<int> softDeleteDocuments(Set<String> ids) async =>
      softDeleteDocumentsSync(ids);

  @override
  int softDeleteDocumentsSync(Set<String> ids) {
    if (ids.isEmpty) return 0;
    final List<IndexedDocument> removed = <IndexedDocument>[];
    final List<ScanDocument> remaining = <ScanDocument>[];
    for (int i = 0; i < _state.documents.length; i++) {
      final ScanDocument doc = _state.documents[i];
      if (ids.contains(doc.id)) {
        removed.add((index: i, doc: doc));
      } else {
        remaining.add(doc);
      }
    }
    if (removed.isEmpty) return 0;
    final List<TrashItem> trashItems = buildTrashItemsForDocs(
      removed,
      folders: _state.folders,
      startCounter: _state.nextId,
    );
    onAddTrashItems?.call(trashItems);
    _state = _state.copyWith(
      documents: remaining,
      lastUndo: DeleteDocumentsUndo(
        removedEntries: removed,
        trashItemIds: trashItems.map((TrashItem t) => t.id).toSet(),
      ),
      nextId: _state.nextId + trashItems.length,
    );
    _emit();
    return removed.length;
  }

  @override
  Future<LibraryRestoreResult> restoreDocuments(Set<String> ids) async {
    return const LibraryRestoreResult(restoredIds: <String>[]);
  }

  @override
  Future<List<ScanDocument>> duplicateDocuments(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
    CancellationToken? cancelToken,
  }) async => duplicateDocumentsSync(
    ids,
    preallocatedDocIds: preallocatedDocIds,
  );

  @override
  List<ScanDocument> duplicateDocumentsSync(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
  }) {
    if (ids.isEmpty) return const <ScanDocument>[];
    int counter = _state.nextId;
    int preIdx = 0;
    final List<ScanDocument> nextDocs = <ScanDocument>[];
    final List<ScanDocument> created = <ScanDocument>[];
    final DateTime now = _nowTimestamp();

    for (final ScanDocument doc in _state.documents) {
      nextDocs.add(doc);
      if (ids.contains(doc.id)) {
        final Set<String> occupied = <String>{
          ...nextDocs
              .where((ScanDocument d) => d.folderId == doc.folderId)
              .map((ScanDocument d) => normalizeNameKey(d.title)),
          ..._state.documents
              .where((ScanDocument d) => d.folderId == doc.folderId)
              .map((ScanDocument d) => normalizeNameKey(d.title)),
        };
        final String newTitle = pickInMemoryUniqueCopyTitle(doc.title, occupied);
        final String newId =
            (preallocatedDocIds != null && preIdx < preallocatedDocIds.length)
                ? preallocatedDocIds[preIdx++]
                : 'doc_copy_$counter';
        final ScanDocument copy = doc.copyWith(
          id: newId,
          title: newTitle,
          modifiedAt: now,
          createdAt: doc.createdAt != null ? now : null,
        );
        final List<LibraryPageRecord>? srcPages = _pagesByDoc[doc.id];
        if (srcPages != null) {
          _pagesByDoc[newId] = srcPages
              .map(
                (LibraryPageRecord p) => LibraryPageRecord(
                  id: '${newId}_p${p.pageIndex}',
                  documentId: newId,
                  pageIndex: p.pageIndex,
                  originalRelPath: p.originalRelPath,
                  processedRelPath: p.processedRelPath,
                  thumbRelPath: p.thumbRelPath,
                  widthPx: p.widthPx,
                  heightPx: p.heightPx,
                  sizeBytes: p.sizeBytes,
                  rotationQuarterTurns: p.rotationQuarterTurns,
                  filterKey: p.filterKey,
                  edits: p.edits,
                  createdAtMs: now.millisecondsSinceEpoch,
                ),
              )
              .toList();
        }
        nextDocs.add(copy);
        created.add(copy);
        counter++;
      }
    }
    _state = _state.copyWith(documents: nextDocs, nextId: counter);
    _emit();
    return created;
  }

  @override
  Future<ScanDocument?> mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) async => mergeDocumentsSync(
    orderedIds,
    preallocatedDocId: preallocatedDocId,
    name: name,
    keepOriginals: keepOriginals,
  );

  @override
  ScanDocument? mergeDocumentsSync(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
  }) {
    final NameValidationResult validation = NameValidator.validateDocumentName(
      name,
      existingNames: _state.documents
          .where((ScanDocument d) => d.folderId == null)
          .map((ScanDocument d) => d.title),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    final result = computeMergeState(
      _state,
      orderedIds,
      name: validation.trimmed,
      keepOriginals: keepOriginals,
      mergedDocId: preallocatedDocId,
      now: _nowTimestamp(),
    );
    if (result == null) return null;
    final List<LibraryPageRecord> mergedPages = <LibraryPageRecord>[];
    int mergedBytes = 0;
    bool allExact = true;
    int pageIdx = 0;
    for (final String srcId in orderedIds) {
      final ScanDocument? srcDoc = _state.documents
          .where((ScanDocument d) => d.id == srcId)
          .firstOrNull;
      if (srcDoc?.sizeBytesExact == null) {
        allExact = false;
      } else {
        mergedBytes += srcDoc!.sizeBytesExact!;
      }
      final List<LibraryPageRecord>? srcPages = _pagesByDoc[srcId];
      if (srcPages != null) {
        for (final LibraryPageRecord p in srcPages) {
          mergedPages.add(
            LibraryPageRecord(
              id: '${result.merged.id}_p$pageIdx',
              documentId: result.merged.id,
              pageIndex: pageIdx,
              originalRelPath: p.originalRelPath,
              processedRelPath: p.processedRelPath,
              thumbRelPath: p.thumbRelPath,
              widthPx: p.widthPx,
              heightPx: p.heightPx,
              sizeBytes: p.sizeBytes,
              rotationQuarterTurns: p.rotationQuarterTurns,
              filterKey: p.filterKey,
              edits: p.edits,
              createdAtMs: _nowTimestamp().millisecondsSinceEpoch,
            ),
          );
          pageIdx++;
        }
      }
    }
    ScanDocument mergedDoc = result.merged.copyWith(
      createdAt: _nowTimestamp(),
      sizeBytesExact: allExact ? mergedBytes : null,
      sizeMb: allExact ? mergedBytes / (1024.0 * 1024.0) : null,
    );
    if (mergedPages.isNotEmpty) {
      _pagesByDoc[mergedDoc.id] = mergedPages;
    }
    final LibraryState updatedState = result.state.copyWith(
      documents: result.state.documents
          .map((ScanDocument d) => d.id == mergedDoc.id ? mergedDoc : d)
          .toList(),
    );
    if (result.trashItems.isNotEmpty) {
      onAddTrashItems?.call(result.trashItems);
    }
    _state = updatedState;
    _emit();
    return mergedDoc;
  }

  @override
  Future<ScanDocument> createDocumentFromPageFiles({
    String? id,
    required String title,
    String? folderId,
    required List<LibraryPageInput> pages,
    bool isFavorite = false,
    bool isLocked = false,
  }) async {
    final NameValidationResult validation = NameValidator.validateDocumentName(
      title,
      existingNames: _state.documents
          .where((ScanDocument d) => d.folderId == folderId)
          .map((ScanDocument d) => d.title),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    final String docId = id ?? 'doc_custom_${_state.nextId}';
    final int totalBytes = pages.fold<int>(
      0,
      (int s, LibraryPageInput p) => s + p.sizeBytes,
    );
    final DateTime now = _clock();
    final ScanDocument doc = ScanDocument(
      id: docId,
      title: validation.trimmed,
      modifiedAt: now,
      createdAt: now,
      pageCount: pages.length,
      sizeMb: totalBytes / (1024.0 * 1024.0),
      sizeBytesExact: totalBytes,
      isFavorite: isFavorite,
      isLocked: isLocked,
      folderId: folderId,
    );
    _pagesByDoc[docId] = <LibraryPageRecord>[
      for (int i = 0; i < pages.length; i++)
        LibraryPageRecord(
          id: '${docId}_p$i',
          documentId: docId,
          pageIndex: i,
          originalRelPath: pages[i].originalRelPath,
          processedRelPath: pages[i].processedRelPath,
          thumbRelPath: pages[i].thumbRelPath,
          widthPx: pages[i].widthPx,
          heightPx: pages[i].heightPx,
          sizeBytes: pages[i].sizeBytes,
          rotationQuarterTurns: pages[i].rotationQuarterTurns,
          filterKey: pages[i].filterKey,
          edits: pages[i].edits,
          createdAtMs: now.millisecondsSinceEpoch,
        ),
    ];
    _state = _state.copyWith(
      documents: <ScanDocument>[doc, ..._state.documents],
      nextId: _state.nextId + 1,
    );
    _emit();
    return doc;
  }

  @override
  Future<ScanDocument> addPages(
    String documentId,
    List<LibraryPageInput> pages,
  ) => throw UnsupportedError('Sample documents get no real pages');

  @override
  Future<void> addImportedDocuments(List<AcceptedImport> items) async =>
      addImportedDocumentsSync(items);

  @override
  void addImportedDocumentsSync(List<AcceptedImport> items) {
    if (items.isEmpty) return;
    int seq = _state.nextId;
    final List<String> existingRootNames = _state.documents
        .where((ScanDocument d) => d.folderId == null)
        .map((ScanDocument d) => d.title)
        .toList();
    final List<ScanDocument> created = <ScanDocument>[];
    final DateTime now = _nowTimestamp();
    for (final AcceptedImport item in items) {
      final String title = uniqueName(item.finalTitle, existingRootNames);
      existingRootNames.add(title);
      created.add(
        ScanDocument(
          id: 'doc_imp_${seq++}',
          title: title,
          modifiedAt: now,
          pageCount: 1,
          sizeMb: item.sizeMb,
          thumbnailVariant: item.isImage
              ? MockDocumentVariant.receipt
              : MockDocumentVariant.invoice,
        ),
      );
    }
    _state = _state.copyWith(
      documents: <ScanDocument>[...created, ..._state.documents],
      nextId: seq,
    );
    _emit();
  }

  @override
  Future<bool> undoLast() async => undoLastSync();

  @override
  bool undoLastSync() {
    final LibraryUndoAction? action = _state.lastUndo;
    if (action == null) return false;
    final result = computeUndoState(_state, action);
    if (result.trashIdsToRemove.isNotEmpty) {
      onRemoveTrashItems?.call(result.trashIdsToRemove);
    }
    _state = result.state;
    _emit();
    return true;
  }

  @override
  String? assignTags(Set<String> docIds, LibraryTagSelection desired) {
    if (docIds.isEmpty) return null;
    final Map<String, Set<String>> prev = <String, Set<String>>{};
    for (final ScanDocument doc in _state.documents) {
      if (docIds.contains(doc.id)) {
        prev[doc.id] = doc.tagIds;
      }
    }
    final TagAssignmentResult result = applyTagSelection(prev, desired);
    if (!result.isValid) return result.error;
    final Map<String, Set<String>> updated = result.updated!;
    _state = _state.copyWith(
      documents: _state.documents
          .map(
            (ScanDocument d) => updated.containsKey(d.id)
                ? d.copyWith(tagIds: updated[d.id])
                : d,
          )
          .toList(),
      lastUndo: AssignTagsUndo(previousTagIdsByDocId: prev),
    );
    _emit();
    return null;
  }

  @override
  Future<String?> assignTagsAsync(
    Set<String> docIds,
    LibraryTagSelection desired,
  ) async => assignTags(docIds, desired);

  @override
  Set<String> removeTagFromAll(String tagId) {
    final Set<String> affected = <String>{};
    final List<ScanDocument> next = _state.documents.map((ScanDocument d) {
      if (!d.tagIds.contains(tagId)) return d;
      affected.add(d.id);
      return d.copyWith(
        tagIds: Set<String>.from(d.tagIds)..remove(tagId),
      );
    }).toList();
    if (affected.isNotEmpty) {
      _state = _state.copyWith(documents: next);
      _emit();
    }
    return affected;
  }

  @override
  void restoreTagOnDocs(String tagId, Set<String> docIds) {
    if (docIds.isEmpty) return;
    _state = _state.copyWith(
      documents: _state.documents.map((ScanDocument d) {
        if (!docIds.contains(d.id)) return d;
        return d.copyWith(tagIds: <String>{...d.tagIds, tagId});
      }).toList(),
    );
    _emit();
  }

  @override
  void restoreFromTrash(List<TrashItem> items) {
    final res = applyTrashRestoreToLibrary(
      currentFolders: _state.folders,
      currentDocs: _state.documents,
      restoredItems: items,
    );
    _state = _state.copyWith(folders: res.folders, documents: res.documents);
    _emit();
  }

  @override
  void revertTrashRestore(List<TrashItem> items) {
    final Set<String> removeDocIds = <String>{
      for (final TrashItem i in items) ?i.sourceDocument?.id,
      for (final TrashItem i in items)
        for (final ScanDocument d
            in i.sourceFolderDocuments ?? const <ScanDocument>[])
          d.id,
    };
    final Set<String> removeFolderIds = <String>{
      for (final TrashItem i in items) ...<String>[
        ?i.sourceFolder?.id,
        for (final ScanFolder f
            in i.sourceFoldersInside ?? const <ScanFolder>[])
          f.id,
      ],
    };
    _state = _state.copyWith(
      folders: _state.folders
          .where((ScanFolder f) => !removeFolderIds.contains(f.id))
          .toList(),
      documents: _state.documents
          .where((ScanDocument d) => !removeDocIds.contains(d.id))
          .toList(),
    );
    _emit();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _foldersController.close();
    await _docsController.close();
    await _activeBytesController.close();
  }
}

/// Computes `title (copy)` / `title (copy N)` avoiding collisions in-memory.
String pickInMemoryUniqueCopyTitle(String baseTitle, Set<String> usedKeys) {
  final String trimmed = baseTitle.trim();
  final String candidate1 = '$trimmed (copy)';
  if (!usedKeys.contains(normalizeNameKey(candidate1))) return candidate1;
  int n = 2;
  while (true) {
    final String c = '$trimmed (copy $n)';
    if (!usedKeys.contains(normalizeNameKey(c))) return c;
    n++;
  }
}
