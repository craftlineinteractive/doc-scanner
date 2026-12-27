import 'dart:io';
import 'dart:math' as math;

import 'package:docscanner/core/scan_engine/domain/look/look_painter.dart';
import 'package:docscanner/core/scan_engine/domain/look/page_look.dart';
import 'package:docscanner/core/scan_engine/domain/look/paper_map.dart';
import 'package:docscanner/dev/scan_lab/generator/flat_page_painter.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_spec.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scene_files.dart';

/// Red, green, blue pixels.
class _Page {
  _Page(this.rgb, this.w, this.h);
  final Uint8List rgb;
  final int w;
  final int h;

  _Page copy() => _Page(Uint8List.fromList(rgb), w, h);

  _Page smaller(int side) {
    final double s = math.min(1, side / math.max(w, h));
    final int ow = (w * s).round(), oh = (h * s).round();
    final Uint8List o = Uint8List(ow * oh * 3);
    for (int y = 0; y < oh; y++) {
      final int y0 = y * h ~/ oh, y1 = math.max(y0 + 1, (y + 1) * h ~/ oh);
      for (int x = 0; x < ow; x++) {
        final int x0 = x * w ~/ ow, x1 = math.max(x0 + 1, (x + 1) * w ~/ ow);
        for (int k = 0; k < 3; k++) {
          int sum = 0;
          for (int j = y0; j < y1; j++) {
            for (int i = x0; i < x1; i++) {
              sum += rgb[(j * w + i) * 3 + k];
            }
          }
          o[(y * ow + x) * 3 + k] = sum ~/ ((y1 - y0) * (x1 - x0));
        }
      }
    }
    return _Page(o, ow, oh);
  }

  _Page looked(PageLook look) {
    final _Page s = smaller(kPaperMapSide), out = copy();
    final PaperMap map = PaperMap.of(
      s.rgb,
      s.w,
      s.h,
      keepsTint: look.filter == PageFilter.vivid,
    );
    paintLook(out.rgb, w, h, map, look);
    return out;
  }

  /// Mean colour of a square around a place given in fractions.
  List<double> at(double fx, double fy, [int r = 4]) {
    final List<double> c = <double>[0, 0, 0];
    int n = 0;
    final int cx = (fx * w).round(), cy = (fy * h).round();
    for (int y = cy - r; y <= cy + r; y++) {
      for (int x = cx - r; x <= cx + r; x++) {
        if (x < 0 || y < 0 || x >= w || y >= h) continue;
        n++;
        for (int k = 0; k < 3; k++) {
          c[k] += rgb[(y * w + x) * 3 + k];
        }
      }
    }
    return <double>[for (final double v in c) v / n];
  }
}

/// White paper, rows of print, a red stamp, yellow marker, a faint pencil line
/// and a grey-blue picture.
_Page _sheet({
  int w = 900,
  int h = 1270,
  List<int> paper = const <int>[250, 250, 250],
}) {
  final Uint8List p = Uint8List(w * h * 3);
  for (int i = 0; i < p.length; i++) {
    p[i] = paper[i % 3];
  }
  void box(double x0, double y0, double x1, double y1, List<int> c) {
    for (int y = (y0 * h).round(); y < y1 * h; y++) {
      for (int x = (x0 * w).round(); x < x1 * w; x++) {
        p.setRange((y * w + x) * 3, (y * w + x) * 3 + 3, c);
      }
    }
  }

  box(0.55, 0.12, 0.85, 0.16, <int>[250, 236, 90]);
  for (int row = 0; row < 40; row++) {
    if (row > 17 && row < 31) continue;
    for (int k = 0; k < 60; k++) {
      if (k % 9 == 8) continue;
      final double x = 0.1 + k * 0.0125, y = 0.08 + row * 0.021;
      box(x, y, x + 0.0024, y + 0.009, <int>[35, 35, 38]);
      box(x, y, x + 0.008, y + 0.0018, <int>[35, 35, 38]);
    }
  }
  box(0.12, 0.5, 0.42, 0.7, <int>[96, 120, 150]);
  box(0.2, 0.55, 0.3, 0.65, <int>[190, 150, 110]);
  box(0.6, 0.52, 0.75, 0.57, <int>[205, 45, 50]);
  // Two pixels wide, 14 percent darker than the paper.
  box(0.5, 0.65, 0.85, 0.65 + 2 / h, <int>[215, 215, 215]);
  return _Page(p, w, h);
}

/// A photo of [page]: warm light falling off to one side, a soft and a hard
/// shadow, and noise.
_Page _photo(
  _Page page, {
  bool shadow = true,
  List<double> light = const <double>[1, 0.95, 0.84],
  double noise = 3,
}) {
  final _Page o = page.copy();
  final math.Random r = math.Random(4);
  for (int y = 0; y < o.h; y++) {
    for (int x = 0; x < o.w; x++) {
      final double fx = x / o.w, fy = y / o.h;
      double l = 0.86 - 0.24 * fx - 0.08 * fy;
      if (shadow) l *= 1 - 0.4 * smooth(0.25, 0.05, fx + 0.3 * fy);
      // A hand or phone: a shadow with an edge of one percent of the page.
      if (shadow) {
        l *=
            1 -
            0.38 * smooth(0.775, 0.785 + 0.005, fx) * smooth(0.70, 0.71, fy);
      }
      final double grain =
          (r.nextDouble() + r.nextDouble() + r.nextDouble() - 1.5) * 2 * noise;
      for (int k = 0; k < 3; k++) {
        final int i = (y * o.w + x) * 3 + k;
        o.rgb[i] = (o.rgb[i] * l * light[k] + grain).round().clamp(0, 255);
      }
    }
  }
  return o;
}

const List<(double, double)> _empty = <(double, double)>[
  (0.04, 0.04),
  (0.04, 0.5),
  (0.05, 0.95),
  (0.5, 0.48),
  (0.5, 0.6),
  (0.96, 0.05),
  (0.96, 0.5),
  (0.93, 0.9),
  (0.9, 0.62), //
];

double _off(List<double> a, List<num> b) => math.sqrt(
  <int>[0, 1, 2]
          .map((int k) => math.pow(a[k] - b[k], 2))
          .reduce((num x, num y) => x + y) /
      3,
);

void main() {
  test('light, shadows and warm colour go; print, stamp and picture stay', () {
    final _Page clean = _sheet(),
        photo = _photo(clean),
        out = photo.looked(const PageLook(PageFilter.enhance));
    for (final (double x, double y) in _empty) {
      expect(
        _off(out.at(x, y), const <int>[246, 246, 246]),
        lessThan(7),
        reason: 'paper $x $y ${out.at(x, y)} was ${photo.at(x, y)}',
      );
    }
    final Map<String, double> errors = <String, double>{
      'stamp': _off(out.at(0.68, 0.545), const <int>[205, 45, 50]),
      'marker': _off(out.at(0.553, 0.158, 1), const <int>[250, 236, 90]),
      'picture': _off(out.at(0.15, 0.6), const <int>[96, 120, 150]),
      'picture 2': _off(out.at(0.25, 0.6), const <int>[190, 150, 110]),
    };
    debugPrint('LOOK enhance colour errors $errors');
    for (final MapEntry<String, double> e in errors.entries) {
      expect(e.value, lessThan(22), reason: e.key);
    }
    final double pencil = out.at(0.6, 0.65 + 1 / out.h, 0)[0];
    expect(pencil, lessThan(228), reason: 'the pencil line is still there');
  });

  test('a page that is already good stays almost the same', () {
    final _Page clean = _sheet(),
        out = clean.looked(const PageLook(PageFilter.enhance));
    double sum = 0;
    for (int i = 0; i < clean.rgb.length; i++) {
      sum += (clean.rgb[i] - out.rgb[i]).abs();
    }
    expect(sum / clean.rgb.length, lessThan(2));
  });

  test('coloured paper keeps its colour, slightly yellow light does not', () {
    for (final List<int> paper in const <List<int>>[
      <int>[250, 214, 120],
      <int>[150, 205, 245],
      <int>[245, 170, 190],
    ]) {
      final _Page out = _photo(
        _sheet(paper: paper),
        light: const <double>[1, 1, 1],
      ).looked(const PageLook(PageFilter.enhance));
      expect(
        _off(out.at(0.5, 0.48), paper),
        lessThan(14),
        reason: '$paper became ${out.at(0.5, 0.48)}',
      );
    }
  });

  test('pale paper: Vivid and Original keep its tint, Enhance whitens it', () {
    double tint(List<double> c) =>
        1 - c.reduce(math.min) / c.reduce(math.max);
    for (final List<int> paper in const <List<int>>[
      <int>[250, 240, 218],
      <int>[222, 236, 250],
      <int>[250, 226, 230],
    ]) {
      final _Page page = _photo(
        _sheet(paper: paper),
        light: const <double>[1, 1, 1],
      );
      List<double> under(PageFilter f) =>
          page.looked(PageLook(f)).at(0.5, 0.48);
      final double real = tint(page.at(0.5, 0.48));
      expect(tint(under(PageFilter.original)), closeTo(real, 0.001));
      expect(tint(under(PageFilter.vivid)), closeTo(real, 0.02));
      expect(tint(under(PageFilter.enhance)), lessThan(0.02));
      final List<double> v = under(PageFilter.vivid);
      expect(v.indexOf(v.reduce(math.max)), paper.indexOf(250));
    }
    // White paper has no tint to keep.
    final _Page white = _photo(
      _sheet(paper: const <int>[250, 249, 247]),
      light: const <double>[1, 1, 1],
    );
    expect(
      tint(white.looked(const PageLook(PageFilter.vivid)).at(0.5, 0.48)),
      lessThan(0.01),
    );
  });

  test('black and white: no specks, thin and faint lines stay', () {
    final _Page out = _photo(
      _sheet(),
      noise: 5,
    ).looked(const PageLook(PageFilter.blackWhite));
    int dark = 0, all = 0;
    for (final (double x, double y) in _empty) {
      for (int dy = -12; dy <= 12; dy++) {
        for (int dx = -12; dx <= 12; dx++) {
          all++;
          if (out.at(x + dx / out.w, y + dy / out.h, 0)[0] < 250) dark++;
        }
      }
    }
    expect(dark / all, lessThan(0.002));
    int kept = 0;
    for (int i = 0; i < 100; i++) {
      final double x = 0.51 + i * 0.0033;
      if (math.min(out.at(x, 0.65, 0)[0], out.at(x, 0.65 + 1 / out.h, 0)[0]) <
          170) {
        kept++;
      }
    }
    debugPrint(
      'LOOK pencil kept $kept of 100, specks ${(dark / all * 100).toStringAsFixed(2)}%',
    );
    expect(kept, greaterThan(90));
  });

  test('the edge of a hard shadow does not become a line', () {
    final _Page photo = _photo(_sheet(), noise: 2);
    for (final (PageFilter f, double least) in const <(PageFilter, double)>[
      (PageFilter.enhance, 228),
      (PageFilter.blackWhite, 235),
    ]) {
      final _Page out = photo.looked(PageLook(f));
      for (double y = 0.73; y < 0.98; y += 0.01) {
        for (double x = 0.76; x < 0.81; x += 0.004) {
          // Only between the rows of print.
          final double row = ((y - 0.08) % 0.021);
          if (row < 0.011 || row > 0.019 || y > 0.9) continue;
          expect(
            out.at(x, y, 1)[1],
            greaterThan(least),
            reason: '${f.name} $x $y',
          );
        }
      }
    }
  });

  test(
    'gray is gray, vivid is stronger, original and strength 0 change nothing',
    () {
      final _Page photo = _photo(_sheet());
      final _Page grey = photo.looked(const PageLook(PageFilter.grey));
      for (int i = 0; i < grey.rgb.length; i += 303) {
        final int p = i - i % 3;
        expect(
          grey.rgb[p] == grey.rgb[p + 1] && grey.rgb[p] == grey.rgb[p + 2],
          isTrue,
        );
      }
      double red(_Page p) {
        final List<double> c = p.at(0.68, 0.545);
        return c[0] - (c[1] + c[2]) / 2;
      }

      expect(
        red(photo.looked(const PageLook(PageFilter.vivid))),
        greaterThan(red(photo.looked(const PageLook(PageFilter.enhance)))),
      );
      expect(photo.looked(PageLook.original).rgb, photo.rgb);
      expect(
        photo.looked(const PageLook(PageFilter.vivid, strength: 0)).rgb,
        photo.rgb,
      );
    },
  );

  test('a small preview looks like the full page', () {
    final _Page full = _photo(_sheet(w: 1800, h: 2540));
    for (final PageFilter f in PageFilter.values) {
      final _Page saved = full.looked(PageLook(f)).smaller(800),
          preview = full.smaller(1600).looked(PageLook(f)).smaller(800);
      double sum = 0;
      for (int i = 0; i < saved.rgb.length; i++) {
        sum += (saved.rgb[i] - preview.rgb[i]).abs();
      }
      debugPrint(
        'LOOK preview ${f.name} differs by ${(sum / saved.rgb.length).toStringAsFixed(2)}',
      );
      expect(sum / saved.rgb.length, lessThan(5), reason: f.name);
    }
  });

  test('tiny, black and one-coloured pages do not break it', () {
    for (final (int w, int h, int v) in <(int, int, int)>[
      (1, 1, 200),
      (3, 900, 0),
      (40, 7, 255),
      (200, 200, 0),
      (300, 200, 128),
    ]) {
      for (final PageFilter f in PageFilter.values) {
        _Page(
          Uint8List(w * h * 3)..fillRange(0, w * h * 3, v),
          w,
          h,
        ).looked(PageLook(f));
      }
    }
  });

  testWidgets('generated pages: even paper, true colours', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await (FontLoader('Inter')..addFont(interFont())).load();
      const String out = String.fromEnvironment('LOOK_OUT');
      for (final PageKind kind in PageKind.values) {
        final Uint8List flat = await paintFlatPage(kind, 5);
        final Uint8List rgb = Uint8List(kind.width * kind.height * 3);
        for (int i = 0, k = 0; k < rgb.length; i += 4, k += 3) {
          rgb.setRange(k, k + 3, flat, i);
        }
        final _Page clean = _Page(rgb, kind.width, kind.height);
        final _Page photo = _photo(clean),
            good = clean.looked(const PageLook(PageFilter.enhance));
        final _Page done = photo.looked(const PageLook(PageFilter.enhance));
        double before = 0, after = 0;
        for (int i = 0; i < rgb.length; i++) {
          before += (photo.rgb[i] - good.rgb[i]).abs();
          after += (done.rgb[i] - good.rgb[i]).abs();
        }
        debugPrint(
          'LOOK ${kind.name.padRight(10)} difference to the clean page ${(before / rgb.length).toStringAsFixed(1)} -> ${(after / rgb.length).toStringAsFixed(1)}',
        );
        expect(after, lessThan(before * 0.5), reason: kind.name);
        if (out.isEmpty) continue;
        for (final (String name, _Page p) in <(String, _Page)>[
          ('0photo', photo),
          for (final PageFilter f in PageFilter.values.skip(1))
            (f.name, photo.looked(PageLook(f))), //
        ]) {
          File(
            '$out/${kind.name}_${name}_${p.w}x${p.h}.rgb',
          ).writeAsBytesSync(p.rgb);
        }
      }
    });
  });
}
