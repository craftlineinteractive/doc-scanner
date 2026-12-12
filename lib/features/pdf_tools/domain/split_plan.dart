import 'dart:math' as math;
import 'page_range_parser.dart';
import 'tool_limits.dart';

enum SplitMode { ranges, everyN, singlePages, extractSelected }

extension SplitModeLabel on SplitMode {
  String get label {
    switch (this) {
      case SplitMode.ranges:
        return 'Ranges';
      case SplitMode.everyN:
        return 'Every N';
      case SplitMode.singlePages:
        return 'Each page';
      case SplitMode.extractSelected:
        return 'Pick pages';
    }
  }
}

/// A single output file planned by splitting a PDF.
class SplitOutput {
  const SplitOutput({required this.suffix, required this.pages});

  final String suffix;
  final List<int> pages;

  String fileName(String baseName) => '${baseName}_$suffix.pdf';
}

class SplitPlanResult {
  const SplitPlanResult({this.outputs = const <SplitOutput>[], this.error});

  final List<SplitOutput> outputs;
  final String? error;

  bool get isValid => error == null && outputs.isNotEmpty;
}

/// Builds output file plans or returns a validation error for [mode].
SplitPlanResult buildSplitPlan(
  SplitMode mode,
  int pageCount, {
  String rangesInput = '',
  int? n,
  List<int> selectedPages = const <int>[],
}) {
  if (pageCount <= 1) {
    return const SplitPlanResult(error: 'This PDF has only one page');
  }

  switch (mode) {
    case SplitMode.ranges:
      final PageRangeParseResult parsed = parsePageRanges(
        rangesInput,
        pageCount,
      );
      if (!parsed.isValid) {
        return SplitPlanResult(error: parsed.error);
      }
      final List<SplitOutput> outputs = parsed.ranges!
          .map(
            (PageRange r) => SplitOutput(suffix: r.suffix, pages: r.toPages()),
          )
          .toList();
      if (outputs.length > PdfToolLimits.maxSplitOutputs) {
        return const SplitPlanResult(
          error: 'This would create more than 100 files',
        );
      }
      return SplitPlanResult(outputs: outputs);

    case SplitMode.everyN:
      final int maxN = pageCount - 1;
      if (n == null || n < 1 || n > maxN) {
        return SplitPlanResult(error: 'Enter a number from 1 to $maxN');
      }
      final List<SplitOutput> outputs = <SplitOutput>[];
      int part = 1;
      for (int start = 1; start <= pageCount; start += n) {
        final int end = math.min(pageCount, start + n - 1);
        outputs.add(
          SplitOutput(
            suffix: 'part$part',
            pages: <int>[for (int p = start; p <= end; p++) p],
          ),
        );
        part++;
        if (outputs.length > PdfToolLimits.maxSplitOutputs) {
          return const SplitPlanResult(
            error: 'This would create more than 100 files',
          );
        }
      }
      return SplitPlanResult(outputs: outputs);

    case SplitMode.singlePages:
      if (pageCount > PdfToolLimits.maxSplitOutputs) {
        return const SplitPlanResult(
          error: 'This would create more than 100 files',
        );
      }
      return SplitPlanResult(
        outputs: <SplitOutput>[
          for (int p = 1; p <= pageCount; p++)
            SplitOutput(suffix: 'part$p', pages: <int>[p]),
        ],
      );

    case SplitMode.extractSelected:
      final List<int> unique = selectedPages.toSet().toList()..sort();
      if (unique.isEmpty) {
        return const SplitPlanResult(error: 'Select at least one page');
      }
      return SplitPlanResult(
        outputs: <SplitOutput>[
          SplitOutput(suffix: 'extracted', pages: unique),
        ],
      );
  }
}
