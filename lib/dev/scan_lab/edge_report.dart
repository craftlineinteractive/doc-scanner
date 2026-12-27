import 'dart:math' as math;

import '../../core/scan_engine/domain/edges/geometry.dart';
import '../../core/scan_engine/domain/edges/page_edges.dart';

/// Corners in pixels, counted from the middle of the first pixel, as fractions.
List<PagePoint> toFractions(List<PagePoint> corners, int width, int height) =>
    <PagePoint>[
      for (final PagePoint p in corners)
        (x: (p.x + 0.5) / width, y: (p.y + 0.5) / height),
    ];

/// How one photo went.
class EdgeOutcome {
  const EdgeOutcome({
    required this.id,
    required this.group,
    required this.hasPage,
    required this.overlap,
    required this.meanError,
    required this.worstError,
    required this.confidence,
    required this.isSure,
    required this.micros,
  });

  /// Compares [found] with the true pages. [truths] holds one or two pages in
  /// fractions, and is empty for a photo without a page.
  factory EdgeOutcome.of({
    required String id,
    required String group,
    required List<List<PagePoint>> truths,
    required PageEdges found,
    required int width,
    required int height,
    int micros = 0,
  }) {
    List<PagePoint> pixels(List<PagePoint> q) => <PagePoint>[
      for (final PagePoint p in q) (x: p.x * width, y: p.y * height),
    ];
    final List<PagePoint> photo = pixels(const <PagePoint>[
      (x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1), //
    ]);
    final List<PagePoint> mine = pixels(found.corners);
    double overlap = 0, mean = 0, worst = 0;
    for (final List<PagePoint> truth in truths) {
      final List<PagePoint> page = pixels(truth);
      final double o = overlapOf(clipTo(mine, photo), clipTo(page, photo));
      if (o < overlap) continue;
      overlap = o;
      final double diagonal = math.max(
        distanceBetween(page[0], page[2]),
        distanceBetween(page[1], page[3]),
      );
      mean = worst = 0;
      int seen = 0;
      for (int i = 0; i < 4; i++) {
        final PagePoint p = page[i];
        // Nobody can see where a corner outside the photo is.
        if (p.x < 0 || p.y < 0 || p.x > width || p.y > height) continue;
        final double e =
            mine.map((PagePoint q) => distanceBetween(p, q)).reduce(math.min) /
            diagonal *
            100;
        mean += e;
        worst = math.max(worst, e);
        seen++;
      }
      if (seen > 0) mean /= seen;
    }
    return EdgeOutcome(
      id: id,
      group: group,
      hasPage: truths.isNotEmpty,
      overlap: overlap,
      meanError: mean,
      worstError: worst,
      confidence: found.confidence,
      isSure: found.isSure,
      micros: micros,
    );
  }

  /// The same result, counted under another heading.
  EdgeOutcome inGroup(String name) => EdgeOutcome(
    id: id,
    group: name,
    hasPage: hasPage,
    overlap: overlap,
    meanError: meanError,
    worstError: worstError,
    confidence: confidence,
    isSure: isSure,
    micros: micros,
  );

  final String id;
  final String group;
  final bool hasPage;

  /// Shared area over total area, 0 to 1.
  final double overlap;

  /// Percent of the page's diagonal.
  final double meanError;
  final double worstError;
  final double confidence;
  final bool isSure;
  final int micros;

  static const double enough = 0.95;

  bool get isCorrect => hasPage && overlap >= enough;
  bool get isHonest => !isCorrect && !isSure;
  bool get isWrongButSure => !isCorrect && isSure;

  /// Worst cases come first: wrong and sure, then wrong, then right but unsure.
  double get badness => isWrongButSure
      ? 3 + confidence
      : !hasPage
      ? confidence
      : isCorrect
      ? (isSure ? 0 : 1 - confidence)
      : 2 - overlap;
}

/// Figures for one group of photos.
class EdgeGroupResult {
  EdgeGroupResult(this.group, List<EdgeOutcome> all)
    : count = all.length,
      hasPages = all.any((EdgeOutcome o) => o.hasPage),
      correct = all.where((EdgeOutcome o) => o.isCorrect).length,
      correctAndSure = all
          .where((EdgeOutcome o) => o.isCorrect && o.isSure)
          .length,
      honest = all.where((EdgeOutcome o) => o.isHonest).length,
      wrongButSure = all.where((EdgeOutcome o) => o.isWrongButSure).length,
      meanOverlap = _mean(all, (EdgeOutcome o) => o.overlap),
      meanError = _mean(
        all.where((EdgeOutcome o) => o.isCorrect),
        (EdgeOutcome o) => o.meanError,
      ),
      worstError = all
          .where((EdgeOutcome o) => o.isCorrect)
          .fold(0, (double w, EdgeOutcome o) => math.max(w, o.worstError));

  final String group;
  final int count;
  final bool hasPages;
  final int correct;
  final int correctAndSure;
  final int honest;
  final int wrongButSure;
  final double meanOverlap;

  /// Corner errors of the correct ones, in percent of the diagonal.
  final double meanError;
  final double worstError;

  static double _mean(
    Iterable<EdgeOutcome> all,
    double Function(EdgeOutcome) of,
  ) => all.isEmpty ? 0 : all.map(of).reduce((double a, double b) => a + b) / all.length;

  Map<String, Object> toJson() => <String, Object>{
    'count': count,
    'correct': correct,
    'correctAndSure': correctAndSure,
    'honest': honest,
    'wrongButSure': wrongButSure,
    'meanOverlap': double.parse(meanOverlap.toStringAsFixed(4)),
    'meanError': double.parse(meanError.toStringAsFixed(3)),
    'worstError': double.parse(worstError.toStringAsFixed(3)),
  };
}

/// The result of a whole list.
class EdgeReport {
  EdgeReport(this.outcomes, {required this.version, required this.list});

  final List<EdgeOutcome> outcomes;
  final int version;

  /// Name of the list, such as `tuning`.
  final String list;

  late final List<EdgeGroupResult> groups = <EdgeGroupResult>[
    for (final String g in <String>{for (final EdgeOutcome o in outcomes) o.group})
      EdgeGroupResult(g, outcomes.where((EdgeOutcome o) => o.group == g).toList()),
  ];
  late final EdgeGroupResult all = EdgeGroupResult('all', outcomes);

  List<EdgeOutcome> worst([int count = 20]) => (<EdgeOutcome>[...outcomes]
        ..sort((EdgeOutcome a, EdgeOutcome b) {
          final int byBadness = b.badness.compareTo(a.badness);
          return byBadness != 0 ? byBadness : a.id.compareTo(b.id);
        }))
      .take(count)
      .toList();

  int timeAt(double share) {
    final List<int> t = <int>[for (final EdgeOutcome o in outcomes) o.micros]..sort();
    return t.isEmpty ? 0 : t[((t.length - 1) * share).round()];
  }

  Map<String, Object> toJson() => <String, Object>{
    'benchmark': version,
    'list': list,
    'groups': <String, Object>{
      for (final EdgeGroupResult g in groups) g.group: g.toJson(),
      'all': all.toJson(),
    },
  };

  /// What got worse than an earlier result, in words. Empty when nothing did.
  ///
  /// A group may lose [margin] percent points, because one photo more or less
  /// says little. Wrong but sure may never rise.
  List<String> regressionsFrom(Map<String, Object?> baseline, {double margin = 3}) {
    if (baseline['benchmark'] != version || baseline['list'] != list) {
      return <String>['The earlier result is for another list or version.'];
    }
    final List<String> out = <String>[];
    final Map<String, Object?> old = baseline['groups']! as Map<String, Object?>;
    old.forEach((String name, Object? value) {
      final Map<String, Object?> was = value! as Map<String, Object?>;
      final EdgeGroupResult? now = name == 'all'
          ? all
          : groups.where((EdgeGroupResult g) => g.group == name).firstOrNull;
      if (now == null) {
        out.add('$name: missing');
        return;
      }
      for (final (String what, int have) in <(String, int)>[
        ('correct', now.correct), ('correctAndSure', now.correctAndSure), //
      ]) {
        final double before = 100 * (was[what]! as int) / (was['count']! as int);
        final double after = 100 * have / now.count;
        if (after < before - margin) {
          out.add('$name: $what fell from ${before.toStringAsFixed(1)}% '
              'to ${after.toStringAsFixed(1)}%');
        }
      }
      if (now.wrongButSure > (was['wrongButSure']! as int)) {
        out.add('$name: wrong but sure rose from ${was['wrongButSure']} '
            'to ${now.wrongButSure}');
      }
    });
    return out;
  }

  @override
  String toString() {
    final StringBuffer s = StringBuffer()
      ..writeln('List v$version, $list, ${outcomes.length} photos')
      ..writeln('group          n  correct  sure  honest  wrong+sure  overlap  error%  worst%');
    for (final EdgeGroupResult g in <EdgeGroupResult>[...groups, all]) {
      String share(int n) => (100 * n / g.count).toStringAsFixed(1).padLeft(5);
      s.writeln(
        '${g.group.padRight(13)}${'${g.count}'.padLeft(4)}  ${share(g.correct)}  '
        '${share(g.correctAndSure)}  ${share(g.honest)}  ${'${g.wrongButSure}'.padLeft(5)}  '
        '     ${g.meanOverlap.toStringAsFixed(3)}  ${g.meanError.toStringAsFixed(3)}  '
        '${g.worstError.toStringAsFixed(2).padLeft(5)}',
      );
    }
    return s.toString().trimRight();
  }
}
