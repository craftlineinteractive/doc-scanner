import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../home/application/home_providers.dart';
import '../../home/application/library_store.dart';
import '../../home/domain/library_types.dart';
import '../domain/trash_item.dart';
import '../domain/trash_repository.dart';

/// Provider for the in-memory/demo [TrashRepository] dependency.
final Provider<TrashRepository> trashRepositoryProvider =
    Provider<TrashRepository>((ref) => const InMemoryTrashRepository());

/// Production-only DB [PersistentTrashRepository], registered exclusively in
/// `productionOverrides`. Always `null` in demo mode and legacy tests.
final Provider<PersistentTrashRepository?> productionTrashRepositoryProvider =
    Provider<PersistentTrashRepository?>((Ref ref) => null);

/// Active [PersistentTrashRepository] when persistent DB is running outside demo mode.
final Provider<PersistentTrashRepository?> persistentTrashRepositoryProvider =
    Provider<PersistentTrashRepository?>((Ref ref) {
      if (ref.watch(libraryUseDemoModeProvider)) return null;
      return ref.watch(productionTrashRepositoryProvider);
    });

/// Dev-only toggleable per-file delay for permanent delete kill/interleave testing.
class TrashOpsPerFileDelayNotifier extends Notifier<Duration> {
  @override
  Duration build() => Duration.zero;

  void setDelay(Duration delay) => state = delay;
}

final NotifierProvider<TrashOpsPerFileDelayNotifier, Duration>
trashOpsPerFileDelayProvider =
    NotifierProvider<TrashOpsPerFileDelayNotifier, Duration>(
      TrashOpsPerFileDelayNotifier.new,
    );

/// State class for the Trash feature.
class TrashState {
  const TrashState({
    required this.items,
    this.selectedIds = const <String>{},
    this.isSelecting = false,
    this.isLoading = false,
    this.lastRestored = const <TrashItem>[],
    this.lastRestoredIndices = const <String, int>{},
  });

  final List<TrashItem> items;
  final Set<String> selectedIds;
  final bool isSelecting;
  final bool isLoading;
  final List<TrashItem> lastRestored;
  final Map<String, int> lastRestoredIndices;

  int get folderCount => items.where((item) => item.isFolder).length;
  int get documentCount => items.where((item) => !item.isFolder).length;
  bool get isEmpty => items.isEmpty;

  TrashState copyWith({
    List<TrashItem>? items,
    Set<String>? selectedIds,
    bool? isSelecting,
    bool? isLoading,
    List<TrashItem>? lastRestored,
    Map<String, int>? lastRestoredIndices,
  }) {
    return TrashState(
      items: items ?? this.items,
      selectedIds: selectedIds ?? this.selectedIds,
      isSelecting: isSelecting ?? this.isSelecting,
      isLoading: isLoading ?? this.isLoading,
      lastRestored: lastRestored ?? this.lastRestored,
      lastRestoredIndices: lastRestoredIndices ?? this.lastRestoredIndices,
    );
  }
}

/// Riverpod 3.x Notifier managing trash items, batch selection, and restorations.
class TrashNotifier extends Notifier<TrashState> {
  PersistentTrashRepository? _persistent;
  StreamSubscription<List<TrashItem>>? _sub;
  List<String> _lastDbRestoredDocIds = const <String>[];
  List<String> _lastDbRestoredFolderIds = const <String>[];
  bool _disposed = false;

  bool get isPersistent => _persistent != null;

  @override
  TrashState build() {
    _sub?.cancel();
    _sub = null;
    _disposed = false;
    _lastDbRestoredDocIds = const <String>[];
    _lastDbRestoredFolderIds = const <String>[];

    ref.onDispose(() {
      _disposed = true;
      _sub?.cancel();
      _sub = null;
    });

    final PersistentTrashRepository? persistent = ref.watch(
      persistentTrashRepositoryProvider,
    );
    _persistent = persistent;
    if (persistent != null) {
      _sub = persistent.watchTrashedItems().listen(
        (List<TrashItem> nextItems) {
          if (_disposed) return;
          final Set<String> liveIds = nextItems.map((e) => e.id).toSet();
          final Set<String> nextSelected =
              state.selectedIds.where(liveIds.contains).toSet();
          state = state.copyWith(
            items: nextItems,
            selectedIds: nextSelected,
            isSelecting: nextSelected.isNotEmpty && state.isSelecting,
            isLoading: false,
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed) return;
          ref
              .read(libraryFailureQueueProvider.notifier)
              .enqueue(failureFromError(error, stackTrace));
        },
      );
      return const TrashState(items: <TrashItem>[], isLoading: true);
    }

    final TrashRepository repo = ref.watch(trashRepositoryProvider);
    return TrashState(items: repo.getTrashItems());
  }

  /// Adds newly trashed items from the library store to the top of Trash
  /// (in-memory/demo only; persistent mode receives DB stream updates cleanly).
  void addItems(List<TrashItem> newItems) {
    if (_persistent != null || newItems.isEmpty) return;
    state = state.copyWith(items: <TrashItem>[...newItems, ...state.items]);
  }

  /// Removes items by ID (used when undoing a library delete/merge).
  void removeByIds(Set<String> ids) {
    if (_persistent != null || ids.isEmpty) return;
    final List<TrashItem> remaining = state.items
        .where((item) => !ids.contains(item.id))
        .toList();
    final Set<String> nextSelected = Set<String>.from(state.selectedIds)
      ..removeAll(ids);
    state = state.copyWith(
      items: remaining,
      selectedIds: nextSelected,
      isSelecting: nextSelected.isNotEmpty && state.isSelecting,
    );
  }

  /// Persistent DB single-item restore with conflict & missing-folder handling.
  Future<LibraryRestoreResult> restoreItemAsync(TrashItem item) async {
    final PersistentTrashRepository? persistent = _persistent;
    if (persistent == null) {
      final TrashItem? restored = restore(item.id);
      if (restored == null) {
        return const LibraryRestoreResult(restoredIds: <String>[]);
      }
      return LibraryRestoreResult(
        restoredIds: <String>[restored.id],
        restoredToRootIds:
            restored.originalFolderMissing ? <String>[restored.id] : const [],
      );
    }
    try {
      final LibraryRestoreResult res = await persistent.restoreItem(item);
      if (!res.hasConflict && res.restoredIds.isNotEmpty) {
        _recordDbRestored(item, res.restoredIds);
        clearSelection();
      }
      return res;
    } catch (error, stackTrace) {
      ref
          .read(libraryFailureQueueProvider.notifier)
          .enqueue(failureFromError(error, stackTrace));
      return const LibraryRestoreResult(restoredIds: <String>[]);
    }
  }

  /// Persistent DB batch restore for selected items.
  Future<LibraryRestoreResult> restoreSelectedAsync(Set<String> ids) async {
    final List<TrashItem> targets = state.items
        .where((TrashItem i) => ids.contains(i.id))
        .toList();
    return _restoreListAsync(targets);
  }

  /// Persistent DB restore-all.
  Future<LibraryRestoreResult> restoreAllAsync() async {
    return _restoreListAsync(List<TrashItem>.from(state.items));
  }

  Future<LibraryRestoreResult> _restoreListAsync(List<TrashItem> targets) async {
    final PersistentTrashRepository? persistent = _persistent;
    if (persistent == null) {
      return const LibraryRestoreResult(restoredIds: <String>[]);
    }
    try {
      final LibraryRestoreResult res = await persistent.restoreAll(targets);
      if (res.restoredIds.isNotEmpty) {
        _lastDbRestoredFolderIds = targets
            .where((i) => i.isFolder && res.restoredIds.contains(i.id))
            .map((i) => i.id)
            .toList();
        _lastDbRestoredDocIds = targets
            .where((i) => !i.isFolder && res.restoredIds.contains(i.id))
            .map((i) => i.id)
            .toList();
        clearSelection();
      }
      return res;
    } catch (error, stackTrace) {
      ref
          .read(libraryFailureQueueProvider.notifier)
          .enqueue(failureFromError(error, stackTrace));
      return const LibraryRestoreResult(restoredIds: <String>[]);
    }
  }

  void _recordDbRestored(TrashItem item, List<String> restoredIds) {
    if (item.isFolder) {
      _lastDbRestoredFolderIds = <String>[item.id];
      _lastDbRestoredDocIds = const <String>[];
    } else {
      _lastDbRestoredFolderIds = const <String>[];
      _lastDbRestoredDocIds = restoredIds;
    }
  }

  /// Restores a single item synchronously (in-memory/demo) and returns it.
  TrashItem? restore(String id) {
    final int index = state.items.indexWhere((item) => item.id == id);
    if (index == -1) return null;
    final TrashItem item = state.items[index];

    if (_persistent != null) {
      restoreItemAsync(item).ignore();
      return item;
    }

    final List<TrashItem> nextItems = List<TrashItem>.from(state.items)
      ..removeAt(index);
    final Set<String> nextSelected = Set<String>.from(state.selectedIds)
      ..remove(id);

    if (item.sourceDocument != null || item.sourceFolder != null) {
      ref.read(libraryStoreProvider.notifier).restoreFromTrash(<TrashItem>[
        item,
      ]);
    }

    state = state.copyWith(
      items: nextItems,
      selectedIds: nextSelected,
      isSelecting: nextSelected.isNotEmpty && state.isSelecting,
      lastRestored: <TrashItem>[item],
      lastRestoredIndices: <String, int>{id: index},
    );
    return item;
  }

  /// Restores all items in trash (in-memory/demo path).
  List<TrashItem> restoreAll() {
    if (_persistent != null) {
      final List<TrashItem> snapshot = List<TrashItem>.from(state.items);
      restoreAllAsync().ignore();
      return snapshot;
    }

    final List<TrashItem> all = List<TrashItem>.from(state.items);
    final Map<String, int> indices = <String, int>{
      for (int i = 0; i < all.length; i++) all[i].id: i,
    };

    final List<TrashItem> libraryLinked = all
        .where((i) => i.sourceDocument != null || i.sourceFolder != null)
        .toList();
    if (libraryLinked.isNotEmpty) {
      ref.read(libraryStoreProvider.notifier).restoreFromTrash(libraryLinked);
    }

    state = state.copyWith(
      items: const <TrashItem>[],
      selectedIds: const <String>{},
      isSelecting: false,
      lastRestored: all,
      lastRestoredIndices: indices,
    );
    return all;
  }

  /// Re-inserts the last restored item(s) back into Trash.
  void undoRestore() {
    if (_persistent != null) {
      final List<String> docs = _lastDbRestoredDocIds;
      final List<String> folders = _lastDbRestoredFolderIds;
      _lastDbRestoredDocIds = const <String>[];
      _lastDbRestoredFolderIds = const <String>[];
      if (docs.isEmpty && folders.isEmpty) return;
      _persistent!
          .revertRestore(
            restoredDocIds: docs,
            restoredFolderIds: folders,
          )
          .catchError((Object error, StackTrace stackTrace) {
            if (!_disposed) {
              ref
                  .read(libraryFailureQueueProvider.notifier)
                  .enqueue(failureFromError(error, stackTrace));
            }
          });
      return;
    }

    if (state.lastRestored.isEmpty) return;

    final List<TrashItem> libraryLinked = state.lastRestored
        .where((i) => i.sourceDocument != null || i.sourceFolder != null)
        .toList();
    if (libraryLinked.isNotEmpty) {
      ref.read(libraryStoreProvider.notifier).revertTrashRestore(libraryLinked);
    }

    final List<TrashItem> restoredItems = List<TrashItem>.from(state.items);
    for (final TrashItem item in state.lastRestored) {
      final int targetIndex = state.lastRestoredIndices[item.id] ?? 0;
      final int clampedIndex = targetIndex.clamp(0, restoredItems.length);
      restoredItems.insert(clampedIndex, item);
    }

    state = state.copyWith(
      items: restoredItems,
      lastRestored: const <TrashItem>[],
      lastRestoredIndices: const <String, int>{},
    );
  }

  /// Permanently removes the items with the provided IDs (in-memory/demo only).
  void deleteForever(Set<String> ids) {
    if (_persistent != null) return;
    final List<TrashItem> remaining = state.items
        .where((item) => !ids.contains(item.id))
        .toList();
    final Set<String> nextSelected = Set<String>.from(state.selectedIds)
      ..removeAll(ids);

    state = state.copyWith(
      items: remaining,
      selectedIds: nextSelected,
      isSelecting: nextSelected.isNotEmpty && state.isSelecting,
    );
  }

  /// Persistent DB permanent delete of explicit selected Trash items.
  Future<TrashDeleteResult> deleteForeverAsync(Set<String> ids) async {
    final PersistentTrashRepository? persistent = _persistent;
    if (persistent == null) {
      deleteForever(ids);
      return TrashDeleteResult.ok(deletedDocuments: ids.length);
    }
    final List<TrashItem> targets = state.items
        .where((TrashItem i) => ids.contains(i.id))
        .toList();
    if (targets.isEmpty) return const TrashDeleteResult.ok();
    try {
      final TrashDeleteResult res = await persistent.hardDeleteItems(targets);
      if (res.refused) {
        if (!_disposed) {
          ref
              .read(libraryFailureQueueProvider.notifier)
              .enqueue(
                const AppFailure.validation(
                  'One or more items are no longer in Trash',
                ),
              );
        }
        return res;
      }
      if (!_disposed) clearSelection();
      return res;
    } catch (error, stackTrace) {
      if (!_disposed) {
        ref
            .read(libraryFailureQueueProvider.notifier)
            .enqueue(failureFromError(error, stackTrace));
      }
      return const TrashDeleteResult.refused();
    }
  }

  /// Permanently empties all items from trash (in-memory/demo only).
  void emptyTrash() {
    if (_persistent != null) return;
    state = state.copyWith(
      items: const <TrashItem>[],
      selectedIds: const <String>{},
      isSelecting: false,
    );
  }

  /// Persistent DB permanent deletion of every folder and document in Trash.
  Future<TrashDeleteResult> emptyTrashAsync() async {
    final PersistentTrashRepository? persistent = _persistent;
    if (persistent == null) {
      final int count = state.items.length;
      emptyTrash();
      return TrashDeleteResult.ok(deletedDocuments: count);
    }
    try {
      final TrashDeleteResult res = await persistent.emptyTrash();
      if (!_disposed) clearSelection();
      return res;
    } catch (error, stackTrace) {
      if (!_disposed) {
        ref
            .read(libraryFailureQueueProvider.notifier)
            .enqueue(failureFromError(error, stackTrace));
      }
      return const TrashDeleteResult.refused();
    }
  }

  /// Toggles selection of an item.
  void toggleSelect(String id) {
    final Set<String> nextSelected = Set<String>.from(state.selectedIds);
    if (nextSelected.contains(id)) {
      nextSelected.remove(id);
    } else {
      nextSelected.add(id);
    }

    state = state.copyWith(
      selectedIds: nextSelected,
      isSelecting: nextSelected.isNotEmpty,
    );
  }

  /// Enters selection mode with the target item selected.
  void startSelect(String id) {
    state = state.copyWith(selectedIds: <String>{id}, isSelecting: true);
  }

  /// Selects all available items in the trash.
  void selectAll() {
    final Set<String> allIds = state.items.map((e) => e.id).toSet();
    state = state.copyWith(selectedIds: allIds, isSelecting: true);
  }

  /// Clears active selection and leaves selection mode.
  void clearSelection() {
    state = state.copyWith(selectedIds: const <String>{}, isSelecting: false);
  }
}

/// Provider for trash state and mutations.
final NotifierProvider<TrashNotifier, TrashState> trashProvider =
    NotifierProvider<TrashNotifier, TrashState>(TrashNotifier.new);
