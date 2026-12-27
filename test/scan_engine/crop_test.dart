import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docscanner/core/scan_engine/domain/crop/corner_editor.dart';
import 'package:docscanner/core/scan_engine/domain/crop/crop_geometry.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/crop/tilt_finder.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Corners of a page of [ratio] (width over height) seen by a phone camera.
List<PagePoint> _seen(double ratio, double tiltX, double tiltY, double roll, {double focus = 0.78}) {
  const double rad = math.pi / 180;
  final double hw = ratio / 2, hh = 0.5;
  return <PagePoint>[
    for (final (double px, double py) in <(double, double)>[(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)])
      () {
        final double x0 = px * math.cos(roll * rad) - py * math.sin(roll * rad);
        final double y0 = px * math.sin(roll * rad) + py * math.cos(roll * rad);
        final double y1 = y0 * math.cos(tiltX * rad), z1 = y0 * math.sin(tiltX * rad);
        final double x2 = x0 * math.cos(tiltY * rad) + z1 * math.sin(tiltY * rad);
        final double z2 = -x0 * math.sin(tiltY * rad) + z1 * math.cos(tiltY * rad);
        final double depth = 1.6 + z2;
        return (x: 1500 + x2 / depth * focus * 4000, y: 2000 + y1 / depth * focus * 4000);
      }(),
  ];
}

/// Rows of dashes like text, turned by [degrees].
Uint8List _text(int w, int h, double degrees, {int seed = 1}) {
  final Uint8List p = Uint8List(w * h)..fillRange(0, w * h, 235);
  final math.Random r = math.Random(seed);
  final double cs = math.cos(degrees * math.pi / 180), sn = math.sin(degrees * math.pi / 180);
  for (int row = 0; row < 30; row++) {
    double x = w * 0.12;
    final double y = h * 0.1 + row * h * 0.027, end = w * (0.6 + r.nextDouble() * 0.28);
    while (x < end) {
      final double word = 8 + r.nextDouble() * 34;
      for (double dx = 0; dx < word; dx += 0.7) {
        for (double dy = 0; dy < 6; dy += 0.7) {
          if (r.nextInt(3) == 0) continue;
          final double ux = x + dx - w / 2, uy = y + dy - h / 2;
          final int px = (w / 2 + ux * cs - uy * sn).round(), py = (h / 2 + ux * sn + uy * cs).round();
          if (px >= 0 && py >= 0 && px < w && py < h) p[py * w + px] = 60;
        }
      }
      x += word + 7;
    }
  }
  return p;
}

const List<PagePoint> _start = <PagePoint>[
  (x: 0.2, y: 0.2), (x: 0.8, y: 0.2), (x: 0.8, y: 0.8), (x: 0.2, y: 0.8), //
];

CornerEditor _editor() => CornerEditor(width: 3000, height: 4000, automatic: _start);

void main() {
  group('proportions', () {
    test('standard sizes come out exactly, from many angles', () {
      final math.Random r = math.Random(5);
      for (final StandardPage page in StandardPage.values) {
        for (int i = 0; i < 60; i++) {
          final bool wide = i.isOdd;
          final double ratio = wide ? page.ratio : 1 / page.ratio;
          final List<PagePoint> c = _seen(
            ratio, r.nextDouble() * 60 - 30, r.nextDouble() * 60 - 30, r.nextDouble() * 20 - 10,
            focus: 0.7 + r.nextDouble() * 0.2, //
          );
          final PageProportions p = pageProportions(c, 3000, 4000);
          expect(p.standard, page, reason: '${page.name} $i measured ${p.measured}');
          expect(p.ratio, closeTo(ratio, 1e-9));
        }
      }
    });

    test('other shapes stay free and close to the truth', () {
      for (final double ratio in <double>[0.4, 0.9, 1, 1.15, 2.6]) {
        final PageProportions p = pageProportions(_seen(ratio, 20, -12, 5), 3000, 4000);
        expect(p.standard, isNull);
        expect(p.ratio / ratio, closeTo(1, 0.03));
      }
    });

    test('a page seen from straight above does not break it', () {
      final PageProportions p = pageProportions(_seen(1 / StandardPage.a4.ratio, 0, 0, 0), 3000, 4000);
      expect(p.standard, StandardPage.a4);
    });
  });

  test('a known lens measures a page that a guessed lens gets wrong', () {
    // A wide lens and a strong tilt, where the usual lens is far off.
    final List<PagePoint> c = _seen(1 / StandardPage.a4.ratio, 38, 14, 4, focus: 0.6);
    final PageProportions known = pageProportions(c, 3000, 4000, focal: 0.6);
    expect(known.standard, StandardPage.a4);
    final double truth = 1 / StandardPage.a4.ratio;
    final double guessed = pageProportions(c, 3000, 4000).measured;
    expect((known.measured / truth - 1).abs(), lessThan((guessed / truth - 1).abs()));
    // Nonsense in the file counts as unknown.
    expect(pageProportions(c, 3000, 4000, focal: 0).measured, guessed);
  });

  test('the cut lies just inside the corners, but not at the photo border', () {
    final List<PagePoint> t = trimmedCorners(const <PagePoint>[
      (x: 0, y: 100), (x: 900, y: 100), (x: 900, y: 1100), (x: 0, y: 1100), //
    ], 1000, 1200);
    expect(t[0].x, 0, reason: 'the page runs out of the photo here');
    expect(t[0].y, closeTo(103, 0.01));
    expect(t[1].x, closeTo(897.3, 0.01));
    expect(t[2].y, closeTo(1097, 0.01));
    final List<PagePoint> small = trimmedCorners(const <PagePoint>[
      (x: 100, y: 100), (x: 200, y: 100), (x: 200, y: 240), (x: 100, y: 240), //
    ], 1000, 1200);
    expect(small[0], (x: 102, y: 102), reason: 'two pixels at least');
  });

  group('geometry', () {
    test('a plane map hits all four corners', () {
      final List<PagePoint> to = _seen(0.7, 25, 10, 8);
      final PlaneMap m = PlaneMap.between(_start, to)!;
      for (int i = 0; i < 4; i++) {
        expect(distanceBetween(m.apply(_start[i]), to[i]), lessThan(1e-6));
      }
      expect(
        PlaneMap.between(const <PagePoint>[(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 0), (x: 3, y: 0)], to),
        isNull,
      );
    });

    test('the flat page is never larger than the photo or the limit', () {
      const List<PagePoint> c = <PagePoint>[(x: 0, y: 0), (x: 1000, y: 0), (x: 1000, y: 1400), (x: 0, y: 1400)];
      final FlatSize free = FlatSize.of(c, 1000 / 1400, 5000);
      expect((free.width, free.height, free.shrink), (1000, 1400, 1.0));
      final FlatSize small = FlatSize.of(c, 1000 / 1400, 700);
      expect((small.width, small.height), (500, 700));
      expect(small.shrink, closeTo(2, 0.01));
    });
  });

  group('tilt', () {
    test('is found to 0.3 degrees and only fixed when it is there', () {
      for (final double d in <double>[-4.5, -2, -0.7, -0.4, 0.4, 0.9, 2.3, 4.6]) {
        final PrintTilt t = findTilt(_text(640, 900, d, seed: d.round() + 9), 640, 900);
        expect(t.degrees, closeTo(d, 0.3));
        expect(t.isWorthFixing, isTrue, reason: '$d found ${t.degrees} sure ${t.confidence}');
      }
      for (int seed = 0; seed < 8; seed++) {
        expect(findTilt(_text(640, 900, 0, seed: seed), 640, 900).isWorthFixing, isFalse);
      }
    });

    test('a blank page, noise and blobs are left alone', () {
      expect(findTilt(Uint8List(640 * 900)..fillRange(0, 640 * 900, 230), 640, 900).isWorthFixing, isFalse);
      final math.Random r = math.Random(2);
      final Uint8List noise = Uint8List.fromList(List<int>.generate(640 * 900, (_) => 150 + r.nextInt(100)));
      expect(findTilt(noise, 640, 900).isWorthFixing, isFalse);
      final Uint8List blobs = Uint8List(640 * 900)..fillRange(0, 640 * 900, 230);
      for (int i = 0; i < 30; i++) {
        final int cx = 60 + r.nextInt(520), cy = 60 + r.nextInt(780), s = 8 + r.nextInt(30);
        for (int y = -s; y <= s; y++) {
          for (int x = -s; x <= s; x++) {
            if (x * x + y * y < s * s) blobs[(cy + y).clamp(0, 899) * 640 + (cx + x).clamp(0, 639)] = 60;
          }
        }
      }
      expect(findTilt(blobs, 640, 900).isWorthFixing, isFalse);
      expect(findTilt(Uint8List(20), 4, 5).isWorthFixing, isFalse);
    });
  });

  group('corner editor', () {
    test('any drag leaves a page that can be cut out', () {
      final math.Random r = math.Random(11);
      for (int run = 0; run < 60; run++) {
        final CornerEditor e = _editor();
        for (int i = 0; i < 60; i++) {
          if (r.nextBool()) {
            e.moveCorner(r.nextInt(4), (x: r.nextDouble() * 1.6 - 0.3, y: r.nextDouble() * 1.6 - 0.3));
          } else {
            e.moveSide(r.nextInt(4), r.nextDouble() - 0.5, r.nextDouble() - 0.5);
          }
          expect(CornerEditor.isAllowed(e.corners, 3000, 4000), isTrue);
        }
      }
    });

    test('a side moves as a whole, a corner cannot cross to the other side', () {
      final CornerEditor e = _editor()..moveSide(0, 0.3, -0.1);
      expect(e.corners[0].y, closeTo(0.1, 1e-9));
      expect(e.corners[1].y, closeTo(0.1, 1e-9));
      expect(e.corners[0].x, closeTo(0.2, 1e-9));
      e.moveCorner(0, (x: 0.95, y: 0.95));
      expect(signedArea(e.corners), greaterThan(0));
    });

    test('a drag is one step; undo, redo and both resets work', () {
      final CornerEditor e = _editor()..beginDrag();
      for (int i = 1; i <= 10; i++) {
        e.moveCorner(0, (x: 0.2 - i * 0.01, y: 0.2));
      }
      e.endDrag();
      expect(e.corners[0].x, closeTo(0.1, 1e-9));
      e.undo();
      expect(e.corners, _start);
      expect((e.canUndo, e.canRedo), (false, true));
      e.redo();
      expect(e.corners[0].x, closeTo(0.1, 1e-9));
      e.resetToFull();
      expect(e.corners, CornerEditor.full);
      e.resetToAutomatic();
      expect(e.corners, _start);
      e
        ..undo()
        ..undo();
      expect((e.corners[0].x * 100).round(), 10);
      e.moveCorner(2, (x: 0.9, y: 0.9));
      expect(e.canRedo, isFalse);
    });

    test('unusable corners become the whole photo', () {
      for (final List<PagePoint> bad in <List<PagePoint>>[
        <PagePoint>[], _start.reversed.toList(),
        const <PagePoint>[(x: 0, y: 0), (x: 1, y: 1), (x: 1, y: 0), (x: 0, y: 1)],
        const <PagePoint>[(x: double.nan, y: 0), (x: 0, y: 0), (x: 0, y: 0), (x: 0, y: 0)], //
      ]) {
        expect(CornerEditor.allowed(bad, 100, 100), CornerEditor.full);
      }
    });
  });
}
