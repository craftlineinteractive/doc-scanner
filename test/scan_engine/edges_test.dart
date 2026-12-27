import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docscanner/core/scan_engine/domain/edges/corner_refiner.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/core/scan_engine/domain/edges/quad_features.dart';
import 'package:docscanner/core/scan_engine/domain/edges/quad_scorer.dart';
import 'package:docscanner/core/scan_engine/domain/edges/quad_weights.dart';
import 'package:docscanner/dev/scan_lab/edge_report.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scene_files.dart';

typedef Rgb = (int, int, int);

const Rgb _paper = (236, 234, 228);
const Rgb _desk = (92, 70, 52);

/// A photo with one plain sheet. Rims are mixed by how much paper a pixel
/// holds, so the true corners are known to a fraction of a pixel.
RgbImage _sheet(
  int width,
  int height,
  List<PagePoint>? quad, {
  Rgb paper = _paper,
  Rgb desk = _desk,
  double noise = 4,
}) {
  final Uint8List p = Uint8List(width * height * 3);
  final math.Random random = math.Random(5);
  final List<PageLine> sides = <PageLine>[
    if (quad != null)
      for (int i = 0; i < 4; i++) PageLine.through(quad[i], quad[(i + 1) % 4]),
  ];
  for (int y = 0, at = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      double share = quad == null ? 0 : 1;
      for (final PageLine s in sides) {
        share = math.min(
          share,
          (0.5 - s.distance(x.toDouble(), y.toDouble())).clamp(0, 1),
        );
      }
      final double n = (random.nextDouble() - 0.5) * noise;
      for (final (int a, int b) in <(int, int)>[
        (paper.$1, desk.$1), (paper.$2, desk.$2), (paper.$3, desk.$3), //
      ]) {
        p[at++] = (a * share + b * (1 - share) + n).round().clamp(0, 255);
      }
    }
  }
  return RgbImage(p, width, height);
}

RgbImage _quarterTurn(RgbImage i) {
  final Uint8List out = Uint8List(i.rgb.length);
  for (int y = 0; y < i.height; y++) {
    for (int x = 0; x < i.width; x++) {
      final int from = (y * i.width + x) * 3;
      final int to = (x * i.height + (i.height - 1 - y)) * 3;
      out.setRange(to, to + 3, i.rgb, from);
    }
  }
  return RgbImage(out, i.height, i.width);
}

PageEdges _find(RgbImage photo, {EdgeEffort effort = EdgeEffort.full}) =>
    findPageEdges(searchCopy(photo), large: photo, effort: effort);

/// Largest distance between corners in the same place of the list, in pixels.
double _off(List<PagePoint> found, List<PagePoint> truth, RgbImage photo) {
  final List<PagePoint> want = toFractions(truth, photo.width, photo.height);
  double worst = 0;
  for (int i = 0; i < 4; i++) {
    final double dx = (found[i].x - want[i].x) * photo.width;
    final double dy = (found[i].y - want[i].y) * photo.height;
    worst = math.max(worst, math.sqrt(dx * dx + dy * dy));
  }
  return worst;
}

const List<PagePoint> _tilted = <PagePoint>[
  (x: 210.4, y: 180.7), (x: 930.2, y: 240.3), //
  (x: 1010.6, y: 1290.1), (x: 160.9, y: 1370.8),
];

void main() {
  group('geometry', () {
    const List<PagePoint> box = <PagePoint>[
      (x: 10, y: 10), (x: 110, y: 10), (x: 110, y: 160), (x: 10, y: 160), //
    ];

    test('corners come out top left first and clockwise from any order', () {
      for (int a = 0; a < 4; a++) {
        for (int b = 0; b < 4; b++) {
          for (int c = 0; c < 4; c++) {
            if (<int>{a, b, c}.length < 3) continue;
            final int d = 6 - a - b - c;
            expect(
              orderCorners(<PagePoint>[box[a], box[b], box[c], box[d]]),
              box,
            );
          }
        }
      }
    });

    test('a page turned by up to 40 degrees keeps its first corner', () {
      for (int degrees = -40; degrees <= 40; degrees += 5) {
        final double t = degrees * math.pi / 180;
        final List<PagePoint> turned = <PagePoint>[
          for (final PagePoint p in box)
            (
              x: p.x * math.cos(t) - p.y * math.sin(t),
              y: p.x * math.sin(t) + p.y * math.cos(t),
            ),
        ];
        expect(orderCorners(turned.reversed.toList()), turned, reason: '$degrees');
      }
    });

    test('overlap: same, half moved, apart, one inside the other', () {
      List<PagePoint> at(double x, double size) => <PagePoint>[
        (x: x, y: 0), (x: x + size, y: 0), (x: x + size, y: size), (x: x, y: size), //
      ];
      expect(overlapOf(at(0, 100), at(0, 100)), closeTo(1, 1e-9));
      expect(overlapOf(at(0, 100), at(50, 100)), closeTo(1 / 3, 1e-9));
      expect(overlapOf(at(0, 100), at(300, 100)), 0);
      expect(overlapOf(at(0, 100), at(0, 50)), closeTo(0.25, 1e-9));
    });

    test('degenerate shapes are not convex and have no area', () {
      const PagePoint p = (x: 5, y: 5);
      expect(isConvex(const <PagePoint>[p, p, p, p]), isFalse);
      expect(
        isConvex(const <PagePoint>[(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 0), (x: 3, y: 0)]),
        isFalse,
      );
      // Crossed sides.
      expect(isConvex(<PagePoint>[box[0], box[2], box[1], box[3]]), isFalse);
      expect(areaOf(const <PagePoint>[p, p]), 0);
      expect(overlapOf(const <PagePoint>[p, p, p, p], const <PagePoint>[p, p, p, p]), 0);
      expect(const PageLine(1, 0, 3).meet(const PageLine(1, 0, 9)), isNull);
      expect(convexHull(const <PagePoint>[p, p]), hasLength(2));
      expect(hullToQuad(const <PagePoint>[(x: 0, y: 0), (x: 4, y: 0), (x: 0, y: 4)]), isNull);
    });

    test('a folded corner is put back', () {
      final List<PagePoint> quad = hullToQuad(const <PagePoint>[
        (x: 0, y: 0), (x: 85, y: 0), (x: 100, y: 12), (x: 100, y: 150), (x: 0, y: 150), //
      ])!;
      expect(quad, contains(predicate((PagePoint p) => (p.x - 100).abs() < 1e-6 && p.y.abs() < 1e-6)));
    });
  });

  group('scoring', () {
    test('the fitted tables fit together', () {
      final int terms = kQuadFeatureCount * 2 + kPairs.length ~/ 2 + kBends.length;
      expect(kOwnWeights, hasLength(terms));
      expect(kOwnMean, hasLength(terms));
      expect(kBends.length % kBent.length, 0);
      expect(kCompareWeights, hasLength(11));
      expect(kPairs.every((int i) => i >= 0 && i < kQuadFeatureCount), isTrue);
    });

    test('chances add up to at most 1 and the same outline counts once', () {
      final RgbImage photo = _sheet(1200, 1600, _tilted);
      final PageSearch search = PageSearch(searchCopy(photo));
      for (final (String _, void Function() run) in search.steps) {
        run();
      }
      final double total = search.scored.fold(0, (double s, ScoredQuad q) => s + q.chance);
      expect(total, inInclusiveRange(0, 1 + 1e-9));
      for (int i = 1; i < search.scored.length; i++) {
        expect(sameOutline(search.scored[i].quad, search.scored[0].quad, kSameOutline), isFalse);
      }
    });

    test('nothing to score gives nothing', () {
      expect(scoreQuads(const <List<PagePoint>>[], const <List<double>>[]), isEmpty);
    });
  });

  group('finding', () {
    test('a plain sheet is found to half a pixel', () {
      final RgbImage photo = _sheet(1200, 1600, _tilted);
      final PageEdges e = _find(photo);
      expect(e.isSure, isTrue, reason: '${e.confidence}');
      expect(e.doubt, isNull);
      expect(_off(e.corners, _tilted, photo), lessThan(0.5));
    });

    test('the quick search finds it too', () {
      final RgbImage photo = _sheet(1200, 1600, _tilted);
      final PageEdges e = _find(photo, effort: EdgeEffort.quick);
      expect(e.isSure, isTrue);
      expect(_off(e.corners, _tilted, photo), lessThan(0.5));
      // Without the large copy: about one pixel of the small copy.
      expect(
        _off(findPageEdges(searchCopy(photo), effort: EdgeEffort.quick).corners, _tilted, photo),
        lessThan(6),
      );
    });

    test('turning the photo turns the answer', () {
      RgbImage photo = _sheet(1200, 1600, _tilted);
      List<PagePoint> truth = _tilted;
      for (int turn = 1; turn < 4; turn++) {
        truth = orderCorners(<PagePoint>[
          for (final PagePoint p in truth) (x: photo.height - 1 - p.y, y: p.x),
        ]);
        photo = _quarterTurn(photo);
        final PageEdges e = _find(photo);
        expect(e.isSure, isTrue, reason: 'turn $turn');
        expect(_off(e.corners, truth, photo), lessThan(0.6), reason: 'turn $turn');
      }
    });

    test('the same photo gives exactly the same answer', () {
      final RgbImage photo = _sheet(900, 1200, <PagePoint>[
        for (final PagePoint p in _tilted) (x: p.x * 0.75, y: p.y * 0.75), //
      ]);
      final PageEdges a = _find(photo), b = _find(photo);
      expect(b.corners, a.corners);
      expect(b.confidence, a.confidence);
      expect(b.others.length, a.others.length);
    });

    test('an empty desk gives the default frame and says so', () {
      for (final double noise in <double>[0, 6]) {
        final PageEdges e = _find(_sheet(1200, 1600, null, noise: noise));
        expect(e.isSure, isFalse);
        expect(e.doubt, EdgeDoubt.noPage);
        expect(e.corners, PageEdges.defaultFrame);
      }
    });

    test('very small and very narrow photos do not break it', () {
      for (final (int w, int h) in <(int, int)>[
        (1, 1), (2, 3), (7, 7), (16, 512), (512, 5), (60, 40), //
      ]) {
        final RgbImage photo = _sheet(w, h, null, noise: 30);
        for (final EdgeEffort effort in EdgeEffort.values) {
          final PageEdges e = findPageEdges(photo, large: photo, effort: effort);
          expect(e.corners, hasLength(4), reason: '$w x $h');
          expect(e.corners.every((PagePoint p) => p.x.isFinite && p.y.isFinite), isTrue);
          expect(e.confidence, inInclusiveRange(0, 1));
          expect(e.isSure, isFalse, reason: '$w x $h');
        }
      }
    });

    test('an outline is always usable: four corners, convex, in order', () {
      final math.Random r = math.Random(9);
      for (int i = 0; i < 12; i++) {
        // Random blocks, nothing like a page.
        final Uint8List p = Uint8List(384 * 512 * 3);
        for (int b = 0; b < 40; b++) {
          final int x0 = r.nextInt(360), y0 = r.nextInt(490);
          final int x1 = math.min(384, x0 + 8 + r.nextInt(120));
          final int y1 = math.min(512, y0 + 8 + r.nextInt(120));
          final int red = r.nextInt(256), green = r.nextInt(256), blue = r.nextInt(256);
          for (int y = y0; y < y1; y++) {
            for (int x = x0; x < x1; x++) {
              final int at = (y * 384 + x) * 3;
              p[at] = red;
              p[at + 1] = green;
              p[at + 2] = blue;
            }
          }
        }
        final PageEdges e = findPageEdges(RgbImage(p, 384, 512));
        for (final List<PagePoint> q in <List<PagePoint>>[
          e.corners, for (final PageOutline o in e.others) o.corners, //
        ]) {
          expect(isConvex(q), isTrue);
          expect(signedArea(q), greaterThan(0));
          expect(orderCorners(q), q);
        }
        expect(e.others.length, lessThanOrEqualTo(3));
        final PageSearch search = PageSearch(RgbImage(p, 384, 512));
        for (final (String _, void Function() run) in search.steps) {
          run();
        }
        final List<double> behind = <double>[
          for (final ScoredQuad q in search.scored.skip(1)) q.chance,
        ];
        expect(behind, <double>[...behind]..sort((double a, double b) => b.compareTo(a)));
        expect(e.isSure, e.doubt == null);
      }
    });

    test('refining leaves a side alone when there is no edge near it', () {
      final RgbImage photo = _sheet(600, 800, null, noise: 2);
      const List<PagePoint> quad = <PagePoint>[
        (x: 100, y: 100), (x: 500, y: 100), (x: 500, y: 700), (x: 100, y: 700), //
      ];
      final RefinedCorners r = refineCorners(photo.rgb, 600, 800, quad, reach: 8);
      expect(r.sidesMeasured, 0);
      expect(r.corners, quad);
    });

    test('refining does not jump from a faint edge to a printed line', () {
      final Uint8List rgb = Uint8List(600 * 800 * 3)..fillRange(0, 600 * 800 * 3, 200);
      for (int y = 130; y < 670; y++) {
        for (int x = 130; x < 134; x++) {
          rgb.fillRange((y * 600 + x) * 3, (y * 600 + x) * 3 + 3, 30);
        }
      }
      const List<PagePoint> quad = <PagePoint>[
        (x: 100, y: 100), (x: 500, y: 100), (x: 500, y: 700), (x: 100, y: 700), //
      ];
      expect(refineCorners(rgb, 600, 800, quad, reach: 12).corners, quad);
    });
  });

  group('report', () {
    EdgeOutcome outcome(String id, {double overlap = 1, bool sure = true, bool page = true}) =>
        EdgeOutcome(
          id: id, group: page ? 'normal' : 'noPage', hasPage: page, overlap: overlap,
          meanError: 0.1, worstError: 0.2, confidence: sure ? 0.9 : 0.4, isSure: sure, micros: 1, //
        );

    test('counts right, honest and wrong but sure', () {
      final EdgeReport r = EdgeReport(<EdgeOutcome>[
        outcome('a'), outcome('b', sure: false),
        outcome('c', overlap: 0.4, sure: false), outcome('d', overlap: 0.4),
        outcome('e', overlap: 0, page: false, sure: false), outcome('f', overlap: 0, page: false), //
      ], version: 2, list: 'x');
      final EdgeGroupResult n = r.groups.first;
      expect((n.correct, n.correctAndSure, n.honest, n.wrongButSure), (2, 1, 1, 1));
      expect((r.groups.last.honest, r.groups.last.wrongButSure), (1, 1));
      expect(r.worst(2).map((EdgeOutcome o) => o.id), <String>['d', 'f']);
    });

    test('a drop of more than the margin, or a new wrong but sure, is reported', () {
      EdgeReport with_(int right, {int wrongSure = 0}) => EdgeReport(<EdgeOutcome>[
        for (int i = 0; i < 20; i++)
          i < right
              ? outcome('$i')
              : outcome('$i', overlap: 0.3, sure: i < right + wrongSure),
      ], version: 2, list: 'x');
      final Map<String, Object?> before = with_(18).toJson();
      expect(with_(18).regressionsFrom(before), isEmpty);
      expect(with_(19).regressionsFrom(before), isEmpty);
      expect(with_(17).regressionsFrom(before), isNotEmpty);
      expect(with_(18, wrongSure: 1).regressionsFrom(before), hasLength(2));
      expect(
        EdgeReport(<EdgeOutcome>[outcome('a')], version: 3, list: 'x').regressionsFrom(before),
        hasLength(1),
      );
    });
  });
}
