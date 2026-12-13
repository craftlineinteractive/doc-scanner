/// Categories for Help & FAQ items.
enum FaqCategory {
  scanning('Scanning'),
  organising('Organising'),
  exportPdf('Export and PDF'),
  ocr('Text recognition'),
  backupPrivacy('Backup and privacy'),
  premium('Premium'),
  security('Security');

  const FaqCategory(this.label);

  final String label;
}

/// A single Help & FAQ question and answer entry.
class FaqItem {
  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
  });

  final String id;
  final FaqCategory category;
  final String question;
  final String answer;
}

/// Searches [items] by [query] (max 100 chars) and optional [category].
///
/// Every whitespace-separated token must appear in either the question or the
/// answer (case-insensitive). Scores 3 per token in the question and 1 per
/// token found only in the answer, preserving original order on ties.
List<FaqItem> searchFaq(
  List<FaqItem> items,
  String query, {
  FaqCategory? category,
}) {
  final List<FaqItem> scoped = category == null
      ? items
      : items.where((FaqItem i) => i.category == category).toList();

  final String raw = query.trim().toLowerCase();
  final String bounded = raw.length > 100 ? raw.substring(0, 100) : raw;
  if (bounded.isEmpty) {
    return List<FaqItem>.unmodifiable(scoped);
  }

  final List<String> tokens = bounded
      .split(RegExp(r'\s+'))
      .where((String t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) {
    return List<FaqItem>.unmodifiable(scoped);
  }

  final List<({FaqItem item, int score, int index})> scored =
      <({FaqItem item, int score, int index})>[];

  for (int i = 0; i < scoped.length; i++) {
    final FaqItem item = scoped[i];
    final String q = item.question.toLowerCase();
    final String a = item.answer.toLowerCase();

    bool allMatch = true;
    int score = 0;
    for (final String token in tokens) {
      final bool inQ = q.contains(token);
      final bool inA = a.contains(token);
      if (!inQ && !inA) {
        allMatch = false;
        break;
      }
      score += inQ ? 3 : 1;
    }

    if (allMatch) {
      scored.add((item: item, score: score, index: i));
    }
  }

  scored.sort((a, b) {
    final int byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return a.index.compareTo(b.index);
  });

  return List<FaqItem>.unmodifiable(scored.map((e) => e.item));
}
