import 'dart:async';

import 'tag.dart';
import 'tag_rules.dart';

/// Persistent CRUD + stream contract for user tags, extending [TagsRepository]
/// so existing demo fixtures implementing [TagsRepository] stay untouched.
abstract class PersistentTagsRepository extends TagsRepository {
  bool get isPersistent;

  Stream<List<Tag>> watchTags();

  Future<List<Tag>> listTags();

  Future<Tag> createTag({
    String? id,
    required String name,
    required String colorKey,
  });

  Future<Tag> updateTag(
    String tagId, {
    required String name,
    required String colorKey,
  });

  Future<({int deletedCount, List<String> documentIds})> deleteTag(String tagId);

  Future<Tag> restoreTag({
    required String id,
    required String name,
    required String colorKey,
    required int createdAtMs,
    required List<String> documentIds,
  });

  Future<void> dispose();
}

/// In-memory [PersistentTagsRepository] backing demo mode and empty preview state.
class InMemoryTagsStoreRepository implements PersistentTagsRepository {
  InMemoryTagsStoreRepository([List<Tag> initialTags = const <Tag>[]])
    : _tags = List<Tag>.from(initialTags),
      _nextSeq = initialTags.length + 1;

  final List<Tag> _tags;
  int _nextSeq;
  final StreamController<List<Tag>> _controller =
      StreamController<List<Tag>>.broadcast();
  bool _disposed = false;

  @override
  bool get isPersistent => false;

  @override
  List<Tag> loadInitialTags() => List<Tag>.unmodifiable(_tags);

  @override
  Map<String, Set<String>> loadInitialDocTags() => const <String, Set<String>>{};

  void _emit() {
    if (!_disposed && !_controller.isClosed) {
      _controller.add(List<Tag>.unmodifiable(_tags));
    }
  }

  @override
  Stream<List<Tag>> watchTags() => _controller.stream;

  @override
  Future<List<Tag>> listTags() async => List<Tag>.unmodifiable(_tags);

  @override
  Future<Tag> createTag({
    String? id,
    required String name,
    required String colorKey,
  }) async {
    final TagNameValidation val = validateTagName(name, _tags);
    if (!val.isValid) {
      throw ArgumentError(val.error);
    }
    final Tag created = Tag(
      id: id ?? 'tag_custom_${_nextSeq++}',
      name: val.trimmed,
      colorKey: colorKey,
    );
    _tags.add(created);
    _emit();
    return created;
  }

  @override
  Future<Tag> updateTag(
    String tagId, {
    required String name,
    required String colorKey,
  }) async {
    final TagNameValidation val = validateTagName(
      name,
      _tags,
      excludeId: tagId,
    );
    if (!val.isValid) {
      throw ArgumentError(val.error);
    }
    late Tag updated;
    for (int i = 0; i < _tags.length; i++) {
      if (_tags[i].id == tagId) {
        updated = _tags[i].copyWith(name: val.trimmed, colorKey: colorKey);
        _tags[i] = updated;
        _emit();
        return updated;
      }
    }
    throw StateError('Tag not found');
  }

  @override
  Future<({int deletedCount, List<String> documentIds})> deleteTag(
    String tagId,
  ) async {
    final int before = _tags.length;
    _tags.removeWhere((Tag t) => t.id == tagId);
    final int removed = before - _tags.length;
    if (removed > 0) _emit();
    return (deletedCount: removed, documentIds: const <String>[]);
  }

  @override
  Future<Tag> restoreTag({
    required String id,
    required String name,
    required String colorKey,
    required int createdAtMs,
    required List<String> documentIds,
  }) async {
    final Tag restored = Tag(
      id: id,
      name: name,
      colorKey: colorKey,
      createdAtMs: createdAtMs,
    );
    if (!_tags.any((Tag t) => t.id == id)) {
      _tags.add(restored);
      _emit();
    }
    return restored;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _controller.close();
  }
}
