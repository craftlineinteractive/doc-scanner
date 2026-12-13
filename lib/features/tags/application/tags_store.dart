import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/application/library_store.dart';
import '../data/mock_tags.dart';
import '../domain/tag.dart';

final Provider<TagsRepository> tagsRepositoryProvider = Provider<TagsRepository>(
  (Ref ref) => const MockTagsRepository(),
);

class TagsState {
  const TagsState({
    required this.tags,
    this.nextId = 1,
    this.lastDeletedTag,
    this.lastDeletedTagIndex,
    this.lastDeletedDocIds = const <String>{},
  });

  final List<Tag> tags;
  final int nextId;
  final Tag? lastDeletedTag;
  final int? lastDeletedTagIndex;
  final Set<String> lastDeletedDocIds;

  TagsState copyWith({
    List<Tag>? tags,
    int? nextId,
    Tag? lastDeletedTag,
    int? lastDeletedTagIndex,
    Set<String>? lastDeletedDocIds,
    bool clearDeleted = false,
  }) {
    return TagsState(
      tags: tags ?? this.tags,
      nextId: nextId ?? this.nextId,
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
  @override
  TagsState build() {
    final TagsRepository repo = ref.watch(tagsRepositoryProvider);
    return TagsState(tags: repo.loadInitialTags());
  }

  Tag createTag({required String name, required String colorKey}) {
    final Tag created = Tag(
      id: 'tag_custom_${state.nextId}',
      name: name.trim(),
      colorKey: colorKey,
    );
    state = state.copyWith(
      tags: <Tag>[...state.tags, created],
      nextId: state.nextId + 1,
    );
    return created;
  }

  void renameTag(String tagId, String newName) {
    final String trimmed = newName.trim();
    state = state.copyWith(
      tags: state.tags
          .map((Tag t) => t.id == tagId ? t.copyWith(name: trimmed) : t)
          .toList(),
    );
  }

  void recolorTag(String tagId, String colorKey) {
    state = state.copyWith(
      tags: state.tags
          .map((Tag t) => t.id == tagId ? t.copyWith(colorKey: colorKey) : t)
          .toList(),
    );
  }

  void updateTag(String tagId, {required String name, required String colorKey}) {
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
  }

  void undoDeleteTag() {
    final Tag? deleted = state.lastDeletedTag;
    final int? index = state.lastDeletedTagIndex;
    if (deleted == null || index == null) return;
    final List<Tag> next = List<Tag>.from(state.tags);
    next.insert(index.clamp(0, next.length), deleted);
    ref
        .read(libraryStoreProvider.notifier)
        .restoreTagOnDocs(deleted.id, state.lastDeletedDocIds);
    state = state.copyWith(tags: next, clearDeleted: true);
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
