import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/theme/folder_style_tokens.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/name_validator.dart';
import '../../guide/application/guide_provider.dart';
import '../../guide/domain/guide_rules.dart';
import '../../import_export/domain/import_rules.dart';
import '../../tags/domain/tag_rules.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/library_repository.dart';
import '../domain/library_types.dart';
import 'home_providers.dart';
import 'library_state.dart';

export 'library_state.dart';
export 'library_undo.dart';

/// Injectable ID generator for deterministic library operations in tests.
final Provider<IdGenerator> libraryIdGeneratorProvider = Provider<IdGenerator>(
  (Ref ref) => IdGenerator(),
);

/// Riverpod 3.x Notifier exposing the active library folders & documents.
///
/// Retains synchronous UI method signatures while orchestrating FIFO writes,
/// stream coalescing, and rollback/error reporting against [LibraryRepository].
class LibraryStoreNotifier extends Notifier<LibraryState> {
  late LibraryRepository _repo;
  StreamSubscription<List<ScanFolder>>? _foldersSub;
  StreamSubscription<List<ScanDocument>>? _docsSub;
  void Function()? _cancelCoalesce;
  Future<void> _writeQueue = Future<void>.value();
  bool _foldersReady = false;
  bool _docsReady = false;
  List<ScanFolder>? _pendingFolders;
  List<ScanDocument>? _pendingDocs;
  LibraryState? _lastCommittedState;
  bool _disposed = false;

  /// True when duplicate/merge perform async multi-file copies and should show
  /// a progress dialog before confirming completion.
  bool get runsHeavyOpsAsync => _repo.runsHeavyOpsAsync;

  /// Waits for all queued background mutations to settle (primarily for tests).
  @visibleForTesting
  Future<void> get idle => _writeQueue;

  @override
  LibraryState build() {
    _repo = ref.watch(libraryRepositoryProvider);
    final WatchCoalesceScheduler scheduler = ref.watch(
      libraryCoalesceSchedulerProvider,
    );
    _disposed = false;
    _cancelCoalesce?.call();
    _cancelCoalesce = null;
    _foldersSub?.cancel();
    _docsSub?.cancel();
    _foldersReady = false;
    _docsReady = false;
    _pendingFolders = null;
    _pendingDocs = null;

    ref.onDispose(() {
      _disposed = true;
      _cancelCoalesce?.call();
      _cancelCoalesce = null;
      _foldersSub?.cancel();
      _docsSub?.cancel();
      _foldersSub = null;
      _docsSub = null;
    });

    if (!_repo.runsHeavyOpsAsync && _repo is SyncLibraryRepository) {
      final LibrarySyncSnapshot snap =
          (_repo as SyncLibraryRepository).currentSnapshot;
      final LibraryState initial = LibraryState(
        folders: snap.folders,
        documents: snap.documents,
        lastUndo: snap.lastUndo,
        nextId: snap.nextId,
      );
      _lastCommittedState = initial;
      return initial;
    }

    _subscribeStreams(scheduler);
    const LibraryState loading = LibraryState(
      folders: <ScanFolder>[],
      documents: <ScanDocument>[],
      isLoading: true,
    );
    _lastCommittedState = loading;
    return loading;
  }

  void _subscribeStreams(WatchCoalesceScheduler scheduler) {
    void scheduleFlush() {
      _cancelCoalesce?.call();
      _cancelCoalesce = scheduler(() {
        _cancelCoalesce = null;
        if (_disposed) return;
        final List<ScanFolder>? folders = _pendingFolders;
        final List<ScanDocument>? docs = _pendingDocs;
        if (!_foldersReady || !_docsReady) return;
        final LibraryState next = LibraryState(
          folders: folders ?? state.folders,
          documents: docs ?? state.documents,
          lastUndo: state.lastUndo,
          nextId: state.nextId,
          isLoading: false,
        );
        _lastCommittedState = next;
        state = next;
      });
    }

    void onStreamError(Object error, StackTrace stackTrace) {
      if (_disposed) return;
      _reportError(error, stackTrace);
    }

    _foldersSub = _repo.watchFolders().listen(
      (List<ScanFolder> folders) {
        _pendingFolders = folders;
        _foldersReady = true;
        scheduleFlush();
      },
      onError: onStreamError,
    );
    _docsSub = _repo.watchDocuments().listen(
      (List<ScanDocument> docs) {
        _pendingDocs = docs;
        _docsReady = true;
        scheduleFlush();
      },
      onError: onStreamError,
    );
  }

  void _reportError(Object error, StackTrace stackTrace) {
    final AppFailure failure = failureFromError(error, stackTrace);
    if (_disposed || failure is CancelledFailure) return;
    ref.read(libraryFailureQueueProvider.notifier).enqueue(failure);
  }

  SyncLibraryRepository? get _sync =>
      (!_repo.runsHeavyOpsAsync && _repo is SyncLibraryRepository)
      ? _repo as SyncLibraryRepository
      : null;

  void _syncFromInMemory() {
    final LibrarySyncSnapshot snap =
        (_repo as SyncLibraryRepository).currentSnapshot;
    final LibraryState next = LibraryState(
      folders: snap.folders,
      documents: snap.documents,
      lastUndo: snap.lastUndo,
      nextId: snap.nextId,
    );
    _lastCommittedState = next;
    state = next;
  }

  Future<T> _enqueue<T>(
    Future<T> Function() action, {
    bool revertOptimisticOnError = true,
  }) {
    final LibraryState? rollbackSnapshot = _lastCommittedState;
    final Completer<T> completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      if (_disposed) {
        completer.completeError(const AppException(AppFailure.cancelled()));
        return;
      }
      try {
        final T res = await action();
        if (!completer.isCompleted) completer.complete(res);
      } catch (error, stackTrace) {
        if (!_disposed && revertOptimisticOnError && rollbackSnapshot != null) {
          state = rollbackSnapshot;
        }
        _reportError(error, stackTrace);
        if (!completer.isCompleted) completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  ScanFolder createFolder({
    required String name,
    required String categoryColorKey,
    required IconData icon,
    String? parentId,
  }) {
    ref.read(guideProvider.notifier).markDone(HomeCard.folders);
    final String iconKey = FolderStyleTokens.keyForIcon(icon);
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final ScanFolder f = sync.createFolderSync(
        name: name,
        categoryColorKey: categoryColorKey,
        iconKey: iconKey,
        parentId: parentId,
      );
      _syncFromInMemory();
      return f;
    }

    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
      existingNames: state.folderNamesIn(parentId),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }

    final String id = ref.read(libraryIdGeneratorProvider).nextId();
    final DateTime now = ref.read(libraryClockProvider)();
    final ScanFolder optimistic = ScanFolder(
      id: id,
      name: validation.trimmed,
      itemCount: 0,
      lastModified: now,
      categoryColorKey: categoryColorKey,
      icon: icon,
      parentId: parentId,
    );
    state = state.copyWith(
      folders: <ScanFolder>[...state.folders, optimistic],
    );
    _enqueue(
      () => _repo.createFolder(
        id: id,
        name: validation.trimmed,
        categoryColorKey: categoryColorKey,
        iconKey: iconKey,
        parentId: parentId,
      ),
    ).catchError((Object _) => optimistic);
    return optimistic;
  }

  void updateFolderStyle(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required IconData icon,
  }) {
    final String iconKey = FolderStyleTokens.keyForIcon(icon);
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.updateFolderStyleSync(
        folderId,
        name: name,
        categoryColorKey: categoryColorKey,
        iconKey: iconKey,
      );
      _syncFromInMemory();
      return;
    }

    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
      existingNames: state.folderNamesIn(
        state.folderById(folderId)?.parentId,
        except: folderId,
      ),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    state = state.copyWith(
      folders: state.folders
          .map(
            (ScanFolder f) => f.id == folderId
                ? f.copyWith(
                    name: validation.trimmed,
                    categoryColorKey: categoryColorKey,
                    icon: icon,
                  )
                : f,
          )
          .toList(),
    );
    _enqueue(
      () => _repo.updateFolderStyle(
        folderId,
        name: validation.trimmed,
        categoryColorKey: categoryColorKey,
        iconKey: iconKey,
      ),
    ).ignore();
  }

  void renameFolder(String folderId, String newName) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.renameFolderSync(folderId, newName);
      _syncFromInMemory();
      return;
    }

    final NameValidationResult validation = NameValidator.validateFolderName(
      newName,
      existingNames: state.folderNamesIn(
        state.folderById(folderId)?.parentId,
        except: folderId,
      ),
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    state = state.copyWith(
      folders: state.folders
          .map(
            (ScanFolder f) =>
                f.id == folderId ? f.copyWith(name: validation.trimmed) : f,
          )
          .toList(),
    );
    _enqueue(
      () => _repo.renameFolder(folderId, validation.trimmed),
    ).ignore();
  }

  /// Puts a folder into [parentId], or at the top. Throws an [AppException]
  /// when it would go into itself or the name is taken there.
  void moveFolder(String folderId, String? parentId) {
    final ScanFolder? folder = state.folderById(folderId);
    if (folder == null || folder.parentId == parentId) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.moveFolderSync(folderId, parentId);
      _syncFromInMemory();
      return;
    }
    state = state.withFolderMoved(folder, parentId);
    _enqueue(() => _repo.moveFolder(folderId, parentId)).ignore();
  }

  void deleteFolder(String folderId) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.softDeleteFolderSync(folderId);
      _syncFromInMemory();
      return;
    }
    final Set<String> ids = state.withFoldersInside(folderId);
    state = state.copyWith(
      folders: state.folders
          .where((ScanFolder f) => !ids.contains(f.id))
          .toList(),
      documents: state.documents
          .where((ScanDocument d) => !ids.contains(d.folderId))
          .toList(),
    );
    _enqueue(() => _repo.softDeleteFolder(folderId)).ignore();
  }

  void moveDocuments(Set<String> ids, String? targetFolderId) {
    if (ids.isEmpty) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.moveDocumentsSync(ids, targetFolderId);
      _syncFromInMemory();
      return;
    }
    final Set<String> occupied = state.documents
        .where(
          (ScanDocument d) =>
              d.folderId == targetFolderId && !ids.contains(d.id),
        )
        .map((ScanDocument d) => normalizeNameKey(d.title))
        .toSet();
    state = state.copyWith(
      documents: state.documents.map((ScanDocument d) {
        if (!ids.contains(d.id)) return d;
        if (occupied.contains(normalizeNameKey(d.title))) return d;
        return d.copyWith(
          folderId: targetFolderId,
          clearFolderId: targetFolderId == null,
        );
      }).toList(),
    );
    _enqueue(() => _repo.moveDocuments(ids, targetFolderId)).ignore();
  }

  void renameDocument(String docId, String newTitle) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.renameDocumentSync(docId, newTitle);
      _syncFromInMemory();
      return;
    }
    final ScanDocument? existing = state.documents
        .where((ScanDocument d) => d.id == docId)
        .firstOrNull;
    if (existing != null) {
      final NameValidationResult validation =
          NameValidator.validateDocumentName(
            newTitle,
            existingNames: state.documents
                .where(
                  (ScanDocument d) =>
                      d.folderId == existing.folderId && d.id != docId,
                )
                .map((ScanDocument d) => d.title),
          );
      if (!validation.isValid) {
        throw AppException(AppFailure.validation(validation.errorMessage!));
      }
      state = state.copyWith(
        documents: state.documents
            .map(
              (ScanDocument d) =>
                  d.id == docId ? d.copyWith(title: validation.trimmed) : d,
            )
            .toList(),
      );
      _enqueue(
        () => _repo.renameDocument(docId, validation.trimmed),
      ).ignore();
    }
  }

  bool toggleFavorite(Set<String> ids) {
    if (ids.isEmpty) return false;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final bool res = sync.toggleFavouriteSync(ids);
      _syncFromInMemory();
      return res;
    }
    final List<ScanDocument> targets = state.documents
        .where((ScanDocument d) => ids.contains(d.id))
        .toList();
    final bool nextVal =
        targets.isNotEmpty && !targets.every((ScanDocument d) => d.isFavorite);
    state = state.copyWith(
      documents: state.documents
          .map(
            (ScanDocument d) =>
                ids.contains(d.id) ? d.copyWith(isFavorite: nextVal) : d,
          )
          .toList(),
    );
    _enqueue(() => _repo.toggleFavourite(ids)).ignore();
    return nextVal;
  }

  void duplicateDocuments(Set<String> ids) {
    if (ids.isEmpty) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.duplicateDocumentsSync(ids);
      _syncFromInMemory();
      return;
    }
    duplicateDocumentsAsync(ids).ignore();
  }

  Future<List<ScanDocument>> duplicateDocumentsAsync(
    Set<String> ids, {
    CancellationToken? cancelToken,
  }) {
    if (ids.isEmpty) return Future<List<ScanDocument>>.value(<ScanDocument>[]);
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final List<ScanDocument> created = sync.duplicateDocumentsSync(ids);
      _syncFromInMemory();
      return Future<List<ScanDocument>>.value(created);
    }
    return _enqueue<List<ScanDocument>>(
      () => _repo.duplicateDocuments(ids, cancelToken: cancelToken),
      revertOptimisticOnError: false,
    );
  }

  void deleteDocuments(Set<String> ids) {
    if (ids.isEmpty) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.softDeleteDocumentsSync(ids);
      _syncFromInMemory();
      return;
    }
    state = state.copyWith(
      documents:
          state.documents.where((ScanDocument d) => !ids.contains(d.id)).toList(),
    );
    _enqueue(() => _repo.softDeleteDocuments(ids)).ignore();
  }

  ScanDocument? mergeDocuments(
    List<String> orderedIds, {
    required String name,
    required bool keepOriginals,
  }) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final ScanDocument? doc = sync.mergeDocumentsSync(
        orderedIds,
        name: name,
        keepOriginals: keepOriginals,
      );
      _syncFromInMemory();
      return doc;
    }
    mergeDocumentsAsync(
      orderedIds,
      name: name,
      keepOriginals: keepOriginals,
    ).ignore();
    return null;
  }

  Future<ScanDocument?> mergeDocumentsAsync(
    List<String> orderedIds, {
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final ScanDocument? doc = sync.mergeDocumentsSync(
        orderedIds,
        name: name,
        keepOriginals: keepOriginals,
      );
      _syncFromInMemory();
      return Future<ScanDocument?>.value(doc);
    }
    final NameValidationResult validation = NameValidator.validateDocumentName(
      name,
      existingNames: state.rootDocuments.map((ScanDocument d) => d.title),
    );
    if (!validation.isValid) {
      final AppFailure failure = AppFailure.validation(validation.errorMessage!);
      ref.read(libraryFailureQueueProvider.notifier).enqueue(failure);
      return Future<ScanDocument?>.error(AppException(failure));
    }
    final String newId = ref.read(libraryIdGeneratorProvider).nextId();
    return _enqueue<ScanDocument?>(
      () => _repo.mergeDocuments(
        orderedIds,
        preallocatedDocId: newId,
        name: validation.trimmed,
        keepOriginals: keepOriginals,
        cancelToken: cancelToken,
      ),
      revertOptimisticOnError: false,
    );
  }

  void addImportedDocuments(List<AcceptedImport> items) {
    if (items.isEmpty) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.addImportedDocumentsSync(items);
      _syncFromInMemory();
      return;
    }
    _enqueue(() => _repo.addImportedDocuments(items)).ignore();
  }

  void setDocumentLocked(Set<String> ids, bool locked) {
    if (ids.isEmpty) return;
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.setLockedSync(ids, locked);
      _syncFromInMemory();
      return;
    }
    state = state.copyWith(
      documents: state.documents
          .map(
            (ScanDocument d) =>
                ids.contains(d.id) ? d.copyWith(isLocked: locked) : d,
          )
          .toList(),
    );
    _enqueue(() => _repo.setLocked(ids, locked)).ignore();
  }

  void markOpened(String documentId) {
    _enqueue(
      () => _repo.markOpened(documentId),
      revertOptimisticOnError: false,
    ).ignore();
  }

  void undoLastAction() {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.undoLastSync();
      _syncFromInMemory();
      return;
    }
    _enqueue(() => _repo.undoLast(), revertOptimisticOnError: false).ignore();
  }

  void restoreFromTrash(List<TrashItem> items) {
    _repo.restoreFromTrash(items);
    if (_sync != null) {
      _syncFromInMemory();
    }
  }

  void revertTrashRestore(List<TrashItem> items) {
    _repo.revertTrashRestore(items);
    if (_sync != null) {
      _syncFromInMemory();
    }
  }

  String? assignTags(Set<String> docIds, Map<String, TriChoice> desired) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final String? err = sync.assignTags(docIds, desired);
      if (err != null) return err;
      _syncFromInMemory();
      return null;
    }

    final Map<String, Set<String>> prev = <String, Set<String>>{
      for (final ScanDocument d in state.documents)
        if (docIds.contains(d.id)) d.id: d.tagIds,
    };
    final TagAssignmentResult res = applyTagSelection(prev, desired);
    if (!res.isValid) return res.error;
    if (res.updated != null) {
      state = state.copyWith(
        documents: state.documents
            .map(
              (ScanDocument d) => res.updated!.containsKey(d.id)
                  ? d.copyWith(tagIds: res.updated![d.id])
                  : d,
            )
            .toList(),
      );
    }
    _enqueue(() => _repo.assignTagsAsync(docIds, desired)).ignore();
    return null;
  }

  Set<String> removeTagFromAll(String tagId) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      final Set<String> affected = sync.removeTagFromAll(tagId);
      _syncFromInMemory();
      return affected;
    }
    final Set<String> affected = state.documents
        .where((ScanDocument d) => d.tagIds.contains(tagId))
        .map((ScanDocument d) => d.id)
        .toSet();
    if (affected.isNotEmpty) {
      state = state.copyWith(
        documents: state.documents.map((ScanDocument d) {
          if (!d.tagIds.contains(tagId)) return d;
          return d.copyWith(tagIds: Set<String>.from(d.tagIds)..remove(tagId));
        }).toList(),
      );
    }
    return affected;
  }

  void restoreTagOnDocs(String tagId, Set<String> docIds) {
    final SyncLibraryRepository? sync = _sync;
    if (sync != null) {
      sync.restoreTagOnDocs(tagId, docIds);
      _syncFromInMemory();
      return;
    }
    if (docIds.isNotEmpty) {
      state = state.copyWith(
        documents: state.documents.map((ScanDocument d) {
          if (!docIds.contains(d.id)) return d;
          return d.copyWith(tagIds: <String>{...d.tagIds, tagId});
        }).toList(),
      );
    }
  }
}

/// Provider exposing the active library store.
final NotifierProvider<LibraryStoreNotifier, LibraryState> libraryStoreProvider =
    NotifierProvider<LibraryStoreNotifier, LibraryState>(
      LibraryStoreNotifier.new,
    );
