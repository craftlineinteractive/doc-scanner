import 'tag.dart';

abstract final class TagLimits {
  static const int maxTags = 30;
  static const int maxTagNameLength = 24;
  static const int maxTagsPerDocument = 10;
}

enum TriChoice { none, some, all }

class TagNameValidation {
  const TagNameValidation.valid(this.trimmed) : error = null;
  const TagNameValidation.invalid(this.error) : trimmed = '';

  final String trimmed;
  final String? error;

  bool get isValid => error == null;
}

class TagAssignmentResult {
  const TagAssignmentResult.success(this.updated) : error = null;
  const TagAssignmentResult.failure(this.error) : updated = null;

  final Map<String, Set<String>>? updated;
  final String? error;

  bool get isValid => error == null && updated != null;
}

final RegExp _forbiddenTagChars = RegExp(r'[#,;/\\\x00-\x1F\x7F]');

/// Validates a tag name (1..24 chars, no `# , ; / \`, unique case-insensitively).
TagNameValidation validateTagName(
  String raw,
  List<Tag> existingTags, {
  String? excludeId,
}) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const TagNameValidation.invalid('Enter a tag name');
  }
  if (trimmed.length > TagLimits.maxTagNameLength) {
    return const TagNameValidation.invalid(
      'Tag name is too long (max 24 characters)',
    );
  }
  if (_forbiddenTagChars.hasMatch(trimmed)) {
    return const TagNameValidation.invalid(
      "Tag name can't contain # , ; / \\",
    );
  }
  final String lower = trimmed.toLowerCase();
  for (final Tag t in existingTags) {
    if (excludeId != null && t.id == excludeId) continue;
    if (t.name.trim().toLowerCase() == lower) {
      return const TagNameValidation.invalid(
        'A tag with this name already exists',
      );
    }
  }
  return TagNameValidation.valid(trimmed);
}

/// Computes whether [tagId] is present on none, some, or all [selectedDocTagIds].
TriChoice computeTriState(
  List<Set<String>> selectedDocTagIds,
  String tagId,
) {
  if (selectedDocTagIds.isEmpty) return TriChoice.none;
  int count = 0;
  for (final Set<String> docTags in selectedDocTagIds) {
    if (docTags.contains(tagId)) count++;
  }
  if (count == 0) return TriChoice.none;
  if (count == selectedDocTagIds.length) return TriChoice.all;
  return TriChoice.some;
}

/// Applies bulk tri-state tag choices, enforcing max 10 tags per document.
TagAssignmentResult applyTagSelection(
  Map<String, Set<String>> currentTagIdsPerDoc,
  Map<String, TriChoice> desired,
) {
  final Map<String, Set<String>> next = <String, Set<String>>{};
  for (final MapEntry<String, Set<String>> entry
      in currentTagIdsPerDoc.entries) {
    final Set<String> updated = Set<String>.from(entry.value);
    for (final MapEntry<String, TriChoice> choice in desired.entries) {
      switch (choice.value) {
        case TriChoice.all:
          updated.add(choice.key);
          break;
        case TriChoice.none:
          updated.remove(choice.key);
          break;
        case TriChoice.some:
          break;
      }
    }
    if (updated.length > TagLimits.maxTagsPerDocument) {
      return const TagAssignmentResult.failure(
        'A document can have up to 10 tags',
      );
    }
    next[entry.key] = updated;
  }
  return TagAssignmentResult.success(next);
}

/// Counts how many documents carry each tag ID.
Map<String, int> tagCounts(Iterable<Set<String>> docTagIds) {
  final Map<String, int> counts = <String, int>{};
  for (final Set<String> set in docTagIds) {
    for (final String id in set) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
  }
  return counts;
}

/// Filters [items] by [tagId] using ID matching.
List<T> filterByTag<T>(
  List<T> items,
  Set<String> Function(T item) getTagIds,
  String tagId,
) {
  return items.where((T item) => getTagIds(item).contains(tagId)).toList();
}
