/// Immutable tag model using one of the 8 existing folder category colour keys.
class Tag {
  const Tag({
    required this.id,
    required this.name,
    required this.colorKey,
  });

  final String id;
  final String name;
  final String colorKey;

  Tag copyWith({String? id, String? name, String? colorKey}) {
    return Tag(
      id: id ?? this.id,
      name: name ?? this.name,
      colorKey: colorKey ?? this.colorKey,
    );
  }
}

/// Persistence abstraction for user tags (in-memory mock in UI phase).
abstract class TagsRepository {
  List<Tag> loadInitialTags();
  Map<String, Set<String>> loadInitialDocTags();
}

/// Production empty [TagsRepository].
class InMemoryTagsRepository implements TagsRepository {
  const InMemoryTagsRepository();

  @override
  List<Tag> loadInitialTags() => const <Tag>[];

  @override
  Map<String, Set<String>> loadInitialDocTags() => const <String, Set<String>>{};
}
