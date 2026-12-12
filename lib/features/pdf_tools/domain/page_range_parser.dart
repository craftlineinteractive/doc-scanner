import 'tool_limits.dart';

/// 1-based inclusive page range.
class PageRange {
  const PageRange(this.start, this.end);

  final int start;
  final int end;

  int get length => end - start + 1;

  String get suffix =>
      start == end ? 'page_$start' : 'pages_$start-$end';

  List<int> toPages() => <int>[
    for (int p = start; p <= end; p++) p,
  ];
}

/// Result of parsing a user-entered page range string.
class PageRangeParseResult {
  const PageRangeParseResult._({this.ranges, this.error});

  const PageRangeParseResult.success(List<PageRange> ranges)
    : this._(ranges: ranges);

  const PageRangeParseResult.failure(String error) : this._(error: error);

  final List<PageRange>? ranges;
  final String? error;

  bool get isValid => error == null && ranges != null;
}

final RegExp _allowedChars = RegExp(r'^[0-9,\-\s]+$');

/// Parses `"1-3, 5, 8-10"` into ordered 1-based inclusive [PageRange]s.
PageRangeParseResult parsePageRanges(String input, int pageCount) {
  final String trimmed = input.trim();
  if (trimmed.isEmpty) {
    return const PageRangeParseResult.failure('Enter page numbers');
  }
  if (!_allowedChars.hasMatch(trimmed)) {
    return const PageRangeParseResult.failure(
      'Use numbers, commas and hyphens only',
    );
  }

  final List<String> rawTokens = trimmed.split(',');
  final List<PageRange> ranges = <PageRange>[];

  for (final String raw in rawTokens) {
    final String token = raw.trim();
    if (token.isEmpty) continue; // Ignore trailing or double commas.

    if (token.contains('-')) {
      final List<String> parts = token.split('-');
      if (parts.length != 2) {
        return const PageRangeParseResult.failure(
          'Use numbers, commas and hyphens only',
        );
      }
      final int? start = int.tryParse(parts[0].trim());
      final int? end = int.tryParse(parts[1].trim());
      if (start == null || end == null) {
        return const PageRangeParseResult.failure(
          'Use numbers, commas and hyphens only',
        );
      }
      if (start == 0 || end == 0) {
        return const PageRangeParseResult.failure('Pages start at 1');
      }
      if (start > end) {
        return PageRangeParseResult.failure('Invalid range $start-$end');
      }
      if (end > pageCount) {
        return PageRangeParseResult.failure(
          'Page $end is out of range (1-$pageCount)',
        );
      }
      ranges.add(PageRange(start, end));
    } else {
      final int? page = int.tryParse(token);
      if (page == null) {
        return const PageRangeParseResult.failure(
          'Use numbers, commas and hyphens only',
        );
      }
      if (page == 0) {
        return const PageRangeParseResult.failure('Pages start at 1');
      }
      if (page > pageCount) {
        return PageRangeParseResult.failure(
          'Page $page is out of range (1-$pageCount)',
        );
      }
      ranges.add(PageRange(page, page));
    }

    if (ranges.length > PdfToolLimits.maxSplitOutputs) {
      return const PageRangeParseResult.failure('Too many ranges');
    }
  }

  if (ranges.isEmpty) {
    return const PageRangeParseResult.failure('Enter page numbers');
  }
  return PageRangeParseResult.success(ranges);
}

/// Returns a sorted, de-duplicated list of 1-based page numbers.
List<int> expandPages(List<PageRange> ranges) {
  final Set<int> unique = <int>{};
  for (final PageRange range in ranges) {
    unique.addAll(range.toPages());
  }
  final List<int> sorted = unique.toList()..sort();
  return sorted;
}
