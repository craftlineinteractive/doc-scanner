import 'dart:math' as math;
import 'dart:typed_data';

import 'corner_refiner.dart';
import 'cue_maps.dart';
import 'geometry.dart';
import 'line_finder.dart';
import 'page_edges.dart';
import 'quad_builder.dart';
import 'quad_features.dart';
import 'quad_scorer.dart';
import 'region_finder.dart';

/// How hard to look.
enum EdgeEffort {
  /// For a photo that was taken or picked.
  full,

  /// For camera frames, where speed matters more than hard cases.
  quick,
}

/// Three bytes a pixel: red, green, blue.
class RgbImage {
  const RgbImage(this.rgb, this.width, this.height);
  final Uint8List rgb;
  final int width;
  final int height;
}

/// Looks for the page on a small copy of about 512 pixels on the long side.
///
/// Split into steps so that the caller can stop between them.
class PageSearch {
  PageSearch(this.image, {this.effort = EdgeEffort.full});

  final RgbImage image;
  final EdgeEffort effort;

  late final CueMaps maps;
  final List<List<PagePoint>> _quads = <List<PagePoint>>[];
  List<ScoredQuad> _scored = const <ScoredQuad>[];

  /// Outlines in pixels of the small copy, best first.
  List<ScoredQuad> get scored => _scored;

  bool get _quick => effort == EdgeEffort.quick;

  /// The steps, in order.
  List<(String, void Function())> get steps => <(String, void Function())>[
    ('edges', () => maps = CueMaps.of(image.rgb, image.width, image.height)),
    (
      'lines',
      () => _quads.addAll(
        quadsFromLines(
          findLines(maps, limit: _quick ? 20 : 34),
          maps,
          limit: _quick ? 24 : 48,
        ),
      ),
    ),
    (
      'regions',
      () => _quads.addAll(
        _quick
            ? findRegions(
                image.rgb,
                maps,
                edgeLevels: const <double>[3.5, 10],
                lightLevels: 3,
              )
            : findRegions(image.rgb, maps),
      ),
    ),
    ('score', _score),
  ];

  /// Every outline with its measures, before scoring. Used to fit the weights.
  (List<List<PagePoint>>, List<List<double>>) measured() {
    final QuadMeter meter = QuadMeter(image.rgb, maps);
    final List<List<PagePoint>> ordered = _quads.map(orderCorners).toList();
    return (ordered, ordered.map(meter.measure).toList());
  }

  void _score() {
    final (List<List<PagePoint>> quads, List<List<double>> f) = measured();
    _scored = scoreQuads(quads, f);
  }

  /// Turns the scores into the answer. With [large], a bigger copy of the same
  /// photo, the corners are measured there to a fraction of a pixel.
  PageEdges finish({RgbImage? large}) {
    final List<PageOutline> found = <PageOutline>[
      for (final ScoredQuad s in _scored.take(4))
        PageOutline(_place(s.quad, large), s.chance),
    ];
    final PageOutline? best = found.firstOrNull;
    if (best == null || best.confidence < PageEdges.showFrom) {
      return PageEdges(
        corners: PageEdges.defaultFrame,
        confidence: best?.confidence ?? 0,
        isSure: false,
        doubt: EdgeDoubt.noPage,
        others: _worthShowing(found),
      );
    }
    final List<PageOutline> others = _worthShowing(found.sublist(1));
    final bool sure = best.confidence >= PageEdges.sureFrom;
    return PageEdges(
      corners: best.corners,
      confidence: best.confidence,
      isSure: sure,
      doubt: sure
          ? null
          : others.isNotEmpty && others.first.confidence > best.confidence * 0.4
          ? EdgeDoubt.twoAlike
          : best.corners.any(_isOutside)
          ? EdgeDoubt.cutOff
          : EdgeDoubt.weakEdges,
      others: others,
    );
  }

  static List<PageOutline> _worthShowing(List<PageOutline> all) => all
      .where((PageOutline o) => o.confidence >= 0.02)
      .take(3)
      .toList();

  static bool _isOutside(PagePoint p) =>
      p.x < -0.01 || p.y < -0.01 || p.x > 1.01 || p.y > 1.01;

  /// From pixels of the small copy to fractions, by way of the large copy.
  List<PagePoint> _place(List<PagePoint> quad, RgbImage? large) {
    // The middle of the first pixel is at half a pixel from the rim.
    final List<PagePoint> rough = <PagePoint>[
      for (final PagePoint p in quad)
        (x: (p.x + 0.5) / image.width, y: (p.y + 0.5) / image.height),
    ];
    if (large == null) return rough;
    final double scale = large.width / image.width;
    final RefinedCorners fine = refineCorners(
      large.rgb,
      large.width,
      large.height,
      <PagePoint>[
        for (final PagePoint p in rough)
          (x: p.x * large.width - 0.5, y: p.y * large.height - 0.5),
      ],
      reach: math.max(4, 4 * scale),
    );
    return orderCorners(<PagePoint>[
      for (final PagePoint p in fine.corners)
        (x: (p.x + 0.5) / large.width, y: (p.y + 0.5) / large.height),
    ]);
  }
}

/// All steps at once.
PageEdges findPageEdges(
  RgbImage small, {
  RgbImage? large,
  EdgeEffort effort = EdgeEffort.full,
}) {
  final PageSearch search = PageSearch(small, effort: effort);
  for (final (String _, void Function() run) in search.steps) {
    run();
  }
  return search.finish(large: large);
}
