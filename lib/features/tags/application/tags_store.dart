import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../guide/application/guide_provider.dart';
import '../../guide/domain/guide_rules.dart';
import '../../home/application/home_providers.dart';
import '../../home/application/library_store.dart';
import '../domain/persistent_tags_repository.dart';
import '../domain/tag.dart';
import '../domain/tag_rules.dart';

final Provider<TagsRepository> tagsRepositoryProvider = Provider<TagsRepository>(
  (Ref ref) => const InMemoryTagsRepository(),
);

/// Production database-backed [PersistentTagsRepository], overridden ONLY in
/// `productionOverrides`. Always `null` in demo and unit-test environments.
final Provider<PersistentTagsRepository?> productionTagsRepositoryProvider =
    Provider<PersistentTagsRepository?>((Ref ref) => null);

/// Active [PersistentTagsRepository]: production DB when not in demo mode and
/// overridden; otherwise an in-memory wrapper over [tagsRepositoryProvider].
final Provider<PersistentTagsRepository> activeTagsRepositoryProvider =
    Provider<PersistentTagsRepository>((Ref ref) {
      final bool isDemo = ref.watch(libraryUseDemoModeProvider);
      final PersistentTagsRepository? prod = ref.watch(
        productionTagsRepositoryProvider,
      );
      if (!isDemo && prod != null) {
        return prod;
      }
      final TagsRepository seed = ref.watch(tagsRepositoryProvider);
      final InMemoryTagsStoreRepository inMem = InMemoryTagsStoreRepository(
        seed.loadInitialTags(),
      );
      ref.onDispose(inMem.dispose);
      return inMem;
    });

/// Live active-document counts per tag ID across non-trashed documents.
final Provider<Map<String, int>> activeTagCountsProvider =
    Provider<Map<String, int>>((Ref ref) {
      final docs = ref.watch(libraryStoreProvider.select((s) => s.documents));
      return tagCounts(docs.map((d) => d.tagIds));
    });

class TagsState {
  const TagsState({
    required this.tags,
    this.nextId = 1,
    this.isLoading = false,
    this.lastDeletedTag,
    this.lastDeletedTagIndex,
    this.lastDeletedDocIds = const <String>{},
  });

  final List<Tag> tags;
  final int nextId;
  final bool isLoading;
  final Tag? lastDeletedTag;
  final int? lastDeletedTagIndex;
  final Set<String> lastDeletedDocIds;

  TagsState copyWith({
    List<Tag>? tags,
    int? nextId,
    bool? isLoading,
    Tag? lastDeletedTag,
    int? lastDeletedTagIndex,
    Set<String>? lastDeletedDocIds,
    bool clearDeleted = false,
  }) {
    return TagsState(
      tags: tags ?? this.tags,
      nextId: nextId ?? this.nextId,
      isLoading: isLoading ?? this.isLoading,
      lastDeletedTag:
          clearDeleted ? null : (lastDeletedTag ?? this.lastDeletedTag),
      lastDeletedTagIndex: clearDeleted
          ? null
          : (lastDeletedTagIndex ?? this.lastDeletedTagIndex),
      lastDeletedDocIds: clearDeleted
          ? const <String>{}
          : (lastDeletedDocIds ?? this.lastDeletedDocIds),
    );
  }
}

class TagsStoreNotifier extends Notifier<TagsState> {
  late PersistentTagsRepository _repo;
  StreamSubscription<List<Tag>>? _sub;
  Future<void> _writeQueue = Future<void>.value();
  TagsState? _lastCommittedState;
  final Map<String, List<String>> _deletedDbDocsByTagId =
      <String, List<String>>{};
  bool _disposed = false;

  @visibleForTesting
  Future<void> get idle => _writeQueue;

  @override
  TagsState build() {
    _repo = ref.watch(activeTagsRepositoryProvider);
    _disposed = false;
    _sub?.cancel();
    _sub = null;

    ref.onDispose(() {
      _disposed = true;
      _sub?.cancel();
      _sub = null;
    });

    if (!_repo.isPersistent) {
      final TagsState initial = TagsState(tags: _repo.loadInitialTags());
      _lastCommittedState = initial;
      return initial;
    }

    _sub = _repo.watchTags().listen(
      (List<Tag> tags) {
        if (_disposed) return;
        final TagsState next = state.copyWith(tags: tags, isLoading: false);
        _lastCommittedState = next;
        state = next;
      },
      onError: (Object error, StackTrace st) {
        if (_disposed) return;
        ref
            .read(libraryFailureQueueProvider.notifier)
            .enqueue(failureFromError(error, st));
      },
    );

    const TagsState loading = TagsState(tags: <Tag>[], isLoading: true);
    _lastCommittedState = loading;
    return loading;
  }

  Future<T> _enqueue<T>(
    Future<T> Function() action, {
    bool revertOptimisticOnError = true,
  }) {
    final TagsState? rollback = _lastCommittedState;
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
        if (!_disposed && revertOptimisticOnError && rollback != null) {
          state = rollback;
        }
        final AppFailure failure = failureFromError(error, stackTrace);
        if (!_disposed && failure is! CancelledFailure) {
          ref.read(libraryFailureQueueProvider.notifier).enqueue(failure);
        }
        if (!completer.isCompleted) completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Tag createTag({required String name, required String colorKey}) {
    final String trimmed = name.trim();
    ref.read(guideProvider.notifier).markDone(HomeCard.tags);
    if (!_repo.isPersistent) {
      final Tag created = Tag(
        id: 'tag_custom_${state.nextId}',
        name: trimmed,
        colorKey: colorKey,
      );
      state = state.copyWith(
        tags: <Tag>[...state.tags, created],
        nextId: state.nextId + 1,
      );
      _lastCommittedState = state;
      return created;
    }

    final String id = ref.read(libraryIdGeneratorProvider).nextId();
    final int nowMs = ref.read(libraryClockProvider)().millisecondsSinceEpoch;
    final Tag optimistic = Tag(
      id: id,
      name: trimmed,
      colorKey: colorKey,
      createdAtMs: nowMs,
    );
    state = state.copyWith(tags: <Tag>[...state.tags, optimistic]);
    _enqueue(
      () => _repo.createTag(id: id, name: trimmed, colorKey: colorKey),
    ).catchError((Object _) => optimistic);
    return optimistic;
  }

  void renameTag(String tagId, String newName) {
    final Tag? current = state.tags.where((t) => t.id == tagId).firstOrNull;
    if (current == null) return;
    updateTag(tagId, name: newName, colorKey: current.colorKey);
  }

  void recolorTag(String tagId, String colorKey) {
    final Tag? current = state.tags.where((t) => t.id == tagId).firstOrNull;
    if (current == null) return;
    updateTag(tagId, name: current.name, colorKey: colorKey);
  }

  void updateTag(
    String tagId, {
    required String name,
    required String colorKey,
  }) {
    final String trimmed = name.trim();
    state = state.copyWith(
      tags: state.tags
          .map(
            (Tag t) => t.id == tagId
                ? t.copyWith(name: trimmed, colorKey: colorKey)
                : t,
          )
          .toList(),
    );
    if (!_repo.isPersistent) {
      _lastCommittedState = state;
      return;
    }
    _enqueue(
      () => _repo.updateTag(tagId, name: trimmed, colorKey: colorKey),
    ).catchError((Object _) => Tag(id: tagId, name: trimmed, colorKey: colorKey));
  }

  void deleteTag(String tagId) {
    final int idx = state.tags.indexWhere((Tag t) => t.id == tagId);
    if (idx == -1) return;
    final Tag target = state.tags[idx];
    final Set<String> affectedDocIds = ref
        .read(libraryStoreProvider.notifier)
        .removeTagFromAll(tagId);
    if (ref.read(homeTagFilterProvider) == tagId) {
      ref.read(homeTagFilterProvider.notifier).clear();
    }
    state = state.copyWith(
      tags: List<Tag>.from(state.tags)..removeAt(idx),
      lastDeletedTag: target,
      lastDeletedTagIndex: idx,
      lastDeletedDocIds: affectedDocIds,
    );
    if (!_repo.isPersistent) {
      _lastCommittedState = state;
      return;
    }
    _deletedDbDocsByTagId[tagId] = affectedDocIds.toList();
    _enqueue(() async {
      final res = await _repo.deleteTag(tagId);
      _deletedDbDocsByTagId[tagId] = res.documentIds;
    }).ignore();
  }

  void undoDeleteTag() {
    final Tag? deleted = state.lastDeletedTag;
    final int? index = state.lastDeletedTagIndex;
    if (deleted == null || index == null) return;
    final Set<String> fallbackDocIds = Set<String>.from(state.lastDeletedDocIds);
    final List<Tag> next = List<Tag>.from(state.tags);
    next.insert(index.clamp(0, next.length), deleted);
    if (!_repo.isPersistent) {
      ref
          .read(libraryStoreProvider.notifier)
          .restoreTagOnDocs(deleted.id, fallbackDocIds);
      state = state.copyWith(tags: next, clearDeleted: true);
      _lastCommittedState = state;
      return;
    }
    state = state.copyWith(tags: next, clearDeleted: true);
    ref
        .read(libraryStoreProvider.notifier)
        .restoreTagOnDocs(deleted.id, fallbackDocIds);
    final int fallbackMs = ref
        .read(libraryClockProvider)()
        .millisecondsSinceEpoch;
    _enqueue(() async {
      final List<String> docIds =
          _deletedDbDocsByTagId.remove(deleted.id) ?? fallbackDocIds.toList();
      await _repo.restoreTag(
        id: deleted.id,
        name: deleted.name,
        colorKey: deleted.colorKey,
        createdAtMs: deleted.createdAtMs ?? fallbackMs,
        documentIds: docIds,
      );
    }).ignore();
  }
}

final NotifierProvider<TagsStoreNotifier, TagsState> tagsStoreProvider =
    NotifierProvider<TagsStoreNotifier, TagsState>(TagsStoreNotifier.new);

/// Active tag ID filter on Home (null = All).
class HomeTagFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? tagId) {
    state = state == tagId ? null : tagId;
  }

  void clear() => state = null;
}

final NotifierProvider<HomeTagFilterNotifier, String?> homeTagFilterProvider =
    NotifierProvider<HomeTagFilterNotifier, String?>(HomeTagFilterNotifier.new);
