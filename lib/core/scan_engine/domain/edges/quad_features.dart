import 'dart:math' as math;
import 'dart:typed_data';

import 'cue_maps.dart';
import 'geometry.dart';

/// What is measured along one side of an outline.
class SideMeasure {
  const SideMeasure({
    required this.support,
    required this.cover,
    required this.contrast,
    required this.evenness,
    required this.carriesOn,
    required this.outside,
    required this.inwardLight,
    required this.inside,
    required this.beyond,
    required this.calmBeyond,
    required this.around,
  });

  /// Strength of the edge in its main direction, 0 to 1.
  final double support;

  /// Share of the side with an edge.
  final double cover;

  /// Colour difference between the strips just inside and just outside.
  final double contrast;

  /// 1 when the strip inside is as calm as blank paper.
  final double evenness;

  /// Strength of the same edge past both corners. A page edge stops there.
  final double carriesOn;

  /// Share of the side outside the photo.
  final double outside;

  /// 1 when inside is lighter everywhere, 0 when it is darker everywhere.
  final double inwardLight;

  /// Mean colour of the strip inside: red, green, blue.
  final (double, double, double) inside;

  /// Mean brightness of the strip outside, 0 to 1, and how calm it is. Light
  /// and calm on all sides means the outline is printed on a larger page.
  final double beyond;
  final double calmBeyond;

  /// Mean colour of the strip outside: red, green, blue.
  final (double, double, double) around;
}

/// Measures outlines on the small copy.
class QuadMeter {
  QuadMeter(this.rgb, this.maps) : _bright = _brightest(rgb);

  final Uint8List rgb;
  final CueMaps maps;

  /// Mean channel value of the brightest pixels in the photo.
  final double _bright;

  static double _brightest(Uint8List rgb) {
    final Int32List histogram = Int32List(256);
    for (int i = 0; i + 2 < rgb.length; i += 3) {
      histogram[(rgb[i] + rgb[i + 1] + rgb[i + 2]) ~/ 3]++;
    }
    int left = rgb.length ~/ 3 * 2 ~/ 100;
    for (int v = 255; v > 0; v--) {
      left -= histogram[v];
      if (left <= 0) return v.toDouble();
    }
    return 1;
  }

  static const int _samples = 44;

  final Float64List _lightAt = Float64List(_samples);
  final Float64List _lightOut = Float64List(_samples);

  bool _sees(double x, double y) =>
      x >= 1 && y >= 1 && x < maps.width - 1 && y < maps.height - 1;

  /// Signed edge strength at a point: positive when the side of ([nx], [ny])
  /// is lighter.
  double _edge(double x, double y, double nx, double ny) {
    double best = 0;
    for (double o = -1.5; o <= 1.5; o += 1) {
      final double px = x + nx * o, py = y + ny * o;
      if (!_sees(px, py)) continue;
      final int at = py.round() * maps.width + px.round();
      if (at >= maps.magnitude.length) continue;
      final double size = maps.magnitude[at];
      if (size < 0.8) continue;
      final double along = (maps.gx[at] * nx + maps.gy[at] * ny) / size;
      final double value = maps.strength[at] * along * along * along.sign;
      if (value.abs() > best.abs()) best = value;
    }
    return best;
  }

  SideMeasure side(PagePoint a, PagePoint b, double inX, double inY) {
    final double length = math.max(1, distanceBetween(a, b));
    final double ux = (b.x - a.x) / length, uy = (b.y - a.y) / length;
    final double deep = math.min(6, length * 0.06 + 2.5);
    double light = 0, dark = 0;
    int hits = 0, seen = 0, strips = 0;
    double diff = 0, up = 0;
    double r = 0, g = 0, bl = 0, beyond = 0;
    double outR = 0, outG = 0, outB = 0;
    for (int i = 0; i < _samples; i++) {
      final double t = 0.03 + 0.94 * i / (_samples - 1);
      final double x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
      if (!_sees(x, y)) continue;
      seen++;
      final double e = _edge(x, y, inX, inY);
      if (e > 0) {
        light += e;
      } else {
        dark -= e;
      }
      if (e.abs() > 0.22) hits++;
      final double ix = x + inX * deep, iy = y + inY * deep;
      final double ox = x - inX * deep, oy = y - inY * deep;
      if (!_sees(ix, iy) || !_sees(ox, oy)) continue;
      final int p = (iy.toInt() * maps.width + ix.toInt()) * 3;
      final int q = (oy.toInt() * maps.width + ox.toInt()) * 3;
      double most = 0, sum = 0;
      for (int k = 0; k < 3; k++) {
        final double d = (rgb[p + k] - rgb[q + k]).toDouble();
        most = math.max(most, d.abs());
        sum += d;
      }
      diff += most;
      if (sum > 0) up++;
      r += rgb[p];
      g += rgb[p + 1];
      bl += rgb[p + 2];
      outR += rgb[q];
      outG += rgb[q + 1];
      outB += rgb[q + 2];
      _lightAt[strips] = (rgb[p] + rgb[p + 1] + rgb[p + 2]) / 3;
      _lightOut[strips] = (rgb[q] + rgb[q + 1] + rgb[q + 2]) / 3;
      beyond += _lightOut[strips];
      strips++;
    }
    // Compare neighbours along the strip: light may drift, print may not.
    double rough = 0, roughOut = 0;
    for (int i = 1; i < strips; i++) {
      rough += math.min(30, (_lightAt[i] - _lightAt[i - 1]).abs());
      roughOut += math.min(30, (_lightOut[i] - _lightOut[i - 1]).abs());
    }
    double past = 0;
    int pastSeen = 0;
    for (int i = 2; i <= 9; i++) {
      final double t = i * 2.5;
      for (final (double x, double y) in <(double, double)>[
        (a.x - ux * t, a.y - uy * t), (b.x + ux * t, b.y + uy * t), //
      ]) {
        if (!_sees(x, y)) continue;
        pastSeen++;
        past += _edge(x, y, inX, inY).abs();
      }
    }
    final double n = math.max(1, seen).toDouble();
    final double s = math.max(1, strips).toDouble();
    return SideMeasure(
      support: math.max(light, dark) / n,
      cover: hits / n,
      contrast: diff / s,
      evenness: strips < 2 ? 0.5 : 1 / (1 + rough / (strips - 1) / 4),
      carriesOn: pastSeen == 0 ? 0 : past / pastSeen,
      outside: 1 - seen / _samples,
      inwardLight: strips == 0 ? 0.5 : up / s,
      inside: (r / s, g / s, bl / s),
      beyond: beyond / s / 255,
      calmBeyond: strips < 2 ? 0.5 : 1 / (1 + roughOut / (strips - 1) / 4),
      around: (outR / s, outG / s, outB / s),
    );
  }

  /// Share of the inside that looks like the paper along the rim, and the mean
  /// brightness inside. A page is mostly blank paper; a screen or a printed
  /// picture is not.
  /// The third number is the share that is much darker than the rim: small for
  /// print, large for a screen in its frame.
  (double, double, double) _paper(List<PagePoint> q, List<SideMeasure> sides) {
    double r = 0, g = 0, b = 0, n = 0;
    for (final SideMeasure s in sides) {
      if (s.outside > 0.6) continue;
      r += s.inside.$1;
      g += s.inside.$2;
      b += s.inside.$3;
      n++;
    }
    int seen = 0, same = 0, dark = 0;
    double light = 0;
    if (n > 0) {
      r /= n;
      g /= n;
      b /= n;
    }
    final double sum = math.max(24, r + g + b);
    for (int i = 0; i < 16; i++) {
      final double u = 0.07 + 0.86 * i / 15;
      for (int k = 0; k < 16; k++) {
        final double v = 0.07 + 0.86 * k / 15;
        final double x =
            (q[0].x * (1 - u) + q[1].x * u) * (1 - v) +
            (q[3].x * (1 - u) + q[2].x * u) * v;
        final double y =
            (q[0].y * (1 - u) + q[1].y * u) * (1 - v) +
            (q[3].y * (1 - u) + q[2].y * u) * v;
        if (!_sees(x, y)) continue;
        final int at = (y.toInt() * maps.width + x.toInt()) * 3;
        final double t = (rgb[at] + rgb[at + 1] + rgb[at + 2]).toDouble();
        seen++;
        light += t;
        // Shade may take some light away but keeps the colour.
        final double shade = t / sum;
        if (shade < 0.45) dark++;
        if (shade < 0.72 || shade > 1.35) continue;
        final double tint =
            (rgb[at] / math.max(24, t) - r / sum).abs() +
            (rgb[at + 2] / math.max(24, t) - b / sum).abs();
        if (tint < 0.07) same++;
      }
    }
    return seen == 0
        ? (0, 0, 0)
        : (same / seen, light / seen / 765, dark / seen);
  }

  /// How much the surface well outside each side differs from the paper inside,
  /// on the side where it differs least. Near zero when a printed frame lies
  /// inside a larger page.
  double _leastStep(List<PagePoint> q, List<SideMeasure> sides, double turn) {
    double least = 1;
    for (int i = 0; i < 4; i++) {
      if (sides[i].outside > 0.6) continue;
      final PagePoint a = q[i], b = q[(i + 1) % 4];
      final double l = math.max(1, distanceBetween(a, b));
      final double ox = (b.y - a.y) / l * turn, oy = -(b.x - a.x) / l * turn;
      double sum = 0;
      int seen = 0;
      for (int k = 0; k < 24; k++) {
        final double t = 0.05 + 0.9 * k / 23;
        final double x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
        final double fx = x + ox * 13, fy = y + oy * 13;
        final double nx = x - ox * 9, ny = y - oy * 9;
        if (!_sees(fx, fy) || !_sees(nx, ny)) continue;
        final int p = (fy.toInt() * maps.width + fx.toInt()) * 3;
        final int n = (ny.toInt() * maps.width + nx.toInt()) * 3;
        double most = 0;
        for (int c = 0; c < 3; c++) {
          most = math.max(most, (rgb[p + c] - rgb[n + c]).abs().toDouble());
        }
        sum += math.min(60, most);
        seen++;
      }
      if (seen > 5) least = math.min(least, sum / seen / 60);
    }
    return least;
  }

  /// Fixed list of numbers for the formula in `quad_scorer.dart`.
  /// [quad] must be ordered and convex.
  List<double> measure(List<PagePoint> quad) {
    final double turn = signedArea(quad) > 0 ? 1 : -1;
    final List<SideMeasure> sides = <SideMeasure>[
      for (int i = 0; i < 4; i++)
        () {
          final PagePoint a = quad[i], b = quad[(i + 1) % 4];
          final double l = math.max(1, distanceBetween(a, b));
          return side(
            a,
            b,
            -(b.y - a.y) / l * turn,
            (b.x - a.x) / l * turn,
          );
        }(),
    ];
    // Sides that lie outside or on the rim of the photo cannot be judged.
    final double w = maps.width.toDouble(), h = maps.height.toDouble();
    bool onRim(int i) {
      final PagePoint a = quad[i], b = quad[(i + 1) % 4];
      final double mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
      return mx < 3 || my < 3 || mx > w - 3 || my > h - 3 ||
          sides[i].outside > 0.6;
    }

    final List<SideMeasure> judged = <SideMeasure>[
      for (int i = 0; i < 4; i++)
        if (!onRim(i)) sides[i],
    ];
    final int rim = 4 - judged.length;
    double mean(double Function(SideMeasure) f) => judged.isEmpty
        ? 0
        : judged.map(f).reduce((double a, double b) => a + b) / judged.length;
    double least(double Function(SideMeasure) f) =>
        judged.isEmpty ? 0 : judged.map(f).reduce(math.min);

    double apart = 0;
    for (int i = 0; i < judged.length; i++) {
      for (int k = i + 1; k < judged.length; k++) {
        final (double, double, double) a = judged[i].inside;
        final (double, double, double) b = judged[k].inside;
        // Shade changes brightness of all channels alike; compare colour.
        final double la = math.max(8, a.$1 + a.$2 + a.$3);
        final double lb = math.max(8, b.$1 + b.$2 + b.$3);
        apart = math.max(
          apart,
          (a.$1 / la - b.$1 / lb).abs() + (a.$3 / la - b.$3 / lb).abs(),
        );
      }
    }
    // A page lies on one desk, so all sides see the same surface outside. The
    // end of a table has floor on one side and more table on the others.
    double lightApart = 0, colourApart = 0;
    for (int i = 0; i < judged.length; i++) {
      for (int k = i + 1; k < judged.length; k++) {
        final (double, double, double) a = judged[i].around;
        final (double, double, double) b = judged[k].around;
        final double la = math.max(24, a.$1 + a.$2 + a.$3);
        final double lb = math.max(24, b.$1 + b.$2 + b.$3);
        lightApart = math.max(lightApart, math.log(la / lb).abs());
        colourApart = math.max(
          colourApart,
          (a.$1 / la - b.$1 / lb).abs() + (a.$3 / la - b.$3 / lb).abs(),
        );
      }
    }
    double worstAngle = 0;
    for (int i = 0; i < 4; i++) {
      worstAngle = math.max(worstAngle, (cornerAngle(quad, i) - 90).abs());
    }
    final List<double> l = <double>[
      for (int i = 0; i < 4; i++)
        distanceBetween(quad[i], quad[(i + 1) % 4]),
    ];
    final double skew =
        (math.log(l[0] / l[2]).abs() + math.log(l[1] / l[3]).abs());
    final double area = areaOf(
      clipTo(quad, <PagePoint>[
        (x: 0, y: 0), (x: w, y: 0), (x: w, y: h), (x: 0, y: h), //
      ]),
    ) / (w * h);
    double cx = 0, cy = 0;
    for (final PagePoint p in quad) {
      cx += p.x / 4 / w;
      cy += p.y / 4 / h;
    }
    final double away = math.max((cx - 0.5).abs(), (cy - 0.5).abs());
    final double side0 = (l[0] + l[2]) / 2, side1 = (l[1] + l[3]) / 2;
    final double ratio = math.min(side0, side1) / math.max(side0, side1);
    final double light = mean(
      (SideMeasure s) => (s.inside.$1 + s.inside.$2 + s.inside.$3) / 765,
    );
    final double colour = mean((SideMeasure s) {
      final double hi = math.max(s.inside.$1, math.max(s.inside.$2, s.inside.$3));
      final double lo = math.min(s.inside.$1, math.min(s.inside.$2, s.inside.$3));
      return (hi - lo) / math.max(20, hi);
    });
    final double inward = mean((SideMeasure s) => s.inwardLight);
    final (double paper, double within, double dark) = _paper(quad, sides);
    double log1(double v) => math.log(1 + v);
    return <double>[
      mean((SideMeasure s) => s.support),
      least((SideMeasure s) => s.support),
      mean((SideMeasure s) => s.cover),
      least((SideMeasure s) => s.cover),
      log1(mean((SideMeasure s) => s.contrast)) / 5,
      log1(least((SideMeasure s) => s.contrast)) / 5,
      mean((SideMeasure s) => s.evenness),
      least((SideMeasure s) => s.evenness),
      mean((SideMeasure s) => s.carriesOn),
      -least((SideMeasure s) => -s.carriesOn),
      (inward - 0.5).abs() * 2,
      inward,
      apart * 5,
      worstAngle / 45,
      skew,
      math.sqrt(area),
      area > 0.9 ? 1 : 0,
      away * 2,
      ratio,
      light,
      colour,
      rim == 0 ? 0 : 1,
      rim > 1 ? 1 : 0,
      rim > 2 ? 1 : 0,
      paper,
      within,
      mean((SideMeasure s) => s.beyond),
      mean((SideMeasure s) => s.calmBeyond),
      light - mean((SideMeasure s) => s.beyond),
      math.min(1.2, light * 255 / _bright),
      math.sqrt(dark),
      math.sqrt(_leastStep(quad, sides, turn)),
      math.min(2, lightApart),
      math.min(1.5, colourApart * 5),
    ];
  }
}

const int kQuadFeatureCount = 34;
