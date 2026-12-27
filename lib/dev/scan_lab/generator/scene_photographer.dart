import 'dart:math' as math;
import 'dart:typed_data';

import 'scene_spec.dart';
import 'seeded_random.dart';

/// One generated photo with everything needed to score later steps.
class ScenePhoto {
  const ScenePhoto({
    required this.rgb,
    required this.width,
    required this.height,
    required this.corners,
    required this.light,
    this.otherPage,
  });

  /// Three bytes a pixel.
  final Uint8List rgb;
  final int width;
  final int height;

  /// True page corners in pixels: top left, top right, bottom right, bottom
  /// left of the *page*. A cut-off corner lies outside the picture.
  ///
  /// Empty when there is no page.
  final List<Corner> corners;

  /// The second sheet, when there is one.
  final List<Corner>? otherPage;

  /// Light at each pixel, 255 is full: uneven light and cast shadow together.
  final Uint8List light;
}

/// Photographs a flat page (RGBA) as [spec] says. Pure Dart; safe in an isolate.
ScenePhoto photograph(SceneSpec spec, Uint8List page) =>
    _Photographer(spec, page).shoot();

class _Photographer {
  _Photographer(this.s, this.page) : w = s.width, h = s.height;

  final SceneSpec s;
  final Uint8List page;
  final int w;
  final int h;

  static final Float64List _toLinear = Float64List.fromList(<double>[
    for (int i = 0; i < 256; i++) math.pow(i / 255, 2.2).toDouble(),
  ]);
  static final Uint8List _toStored = Uint8List.fromList(<int>[
    for (int i = 0; i <= 4096; i++)
      (math.pow(i / 4096, 1 / 2.2) * 255).round(),
  ]);

  ScenePhoto shoot() {
    final Uint8List rgb = _background();
    final Uint8List light = _light();
    List<Corner> corners = const <Corner>[];
    List<Corner>? other;
    if (s.hasPage) {
      if (s.secondPage) {
        other = _beside(_corners(turn: 3), first: false);
        _placePage(rgb, _toPage(other), other);
        corners = _beside(_corners(), first: true);
      } else {
        corners = _corners();
      }
      _placePage(rgb, _toPage(corners), corners);
      if (s.corner == CornerProblem.covered) _finger(rgb, corners);
    }
    _applyLight(rgb, light);
    for (int i = 0; i < 2 && s.blur > 0; i++) {
      _boxBlur(rgb, s.blur);
    }
    _noise(rgb);
    return ScenePhoto(
      rgb: rgb,
      width: w,
      height: h,
      corners: corners,
      otherPage: other,
      light: light,
    );
  }

  static Float64List _toPage(List<Corner> corners) => _homography(
    corners,
    const <Corner>[(x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1)],
  );

  /// Moves one of two sheets to its half of the picture.
  List<Corner> _beside(List<Corner> c, {required bool first}) {
    double cx = 0, cy = 0;
    for (final Corner p in c) {
      cx += p.x / 4;
      cy += p.y / 4;
    }
    final double along = first ? 0.27 : 0.73;
    final double tx = w >= h ? w * along : w * 0.5;
    final double ty = w >= h ? h * 0.5 : h * along;
    return <Corner>[
      for (final Corner p in c) (x: p.x - cx + tx, y: p.y - cy + ty),
    ];
  }

  /// Leans and turns the page in space and looks at it through a lens.
  List<Corner> _corners({double turn = 0}) {
    final double ratio = s.page.width / s.page.height;
    final double ax = s.tiltX * math.pi / 180;
    final double ay = s.tiltY * math.pi / 180;
    final double az = (s.roll + turn) * math.pi / 180;
    final List<Corner> raw = <Corner>[];
    for (final (double, double) p in const <(double, double)>[
      (-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5), //
    ]) {
      final double x0 = p.$1 * ratio, y0 = p.$2;
      final double y1 = y0 * math.cos(ax), z1 = y0 * math.sin(ax);
      final double x2 = x0 * math.cos(ay) + z1 * math.sin(ay);
      final double z2 = -x0 * math.sin(ay) + z1 * math.cos(ay);
      final double depth = 1 + z2 * 0.55;
      final double px = x2 / depth, py = y1 / depth;
      raw.add((
        x: px * math.cos(az) - py * math.sin(az),
        y: px * math.sin(az) + py * math.cos(az),
      ));
    }
    double minX = 9, maxX = -9, minY = 9, maxY = -9;
    for (final Corner c in raw) {
      minX = math.min(minX, c.x);
      maxX = math.max(maxX, c.x);
      minY = math.min(minY, c.y);
      maxY = math.max(maxY, c.y);
    }
    final double scale = s.fill * math.min(w / (maxX - minX), h / (maxY - minY));
    final SeededRandom r = SeededRandom(s.seed ^ 0x33);
    final double roomX = (w - (maxX - minX) * scale) / 2;
    final double roomY = (h - (maxY - minY) * scale) / 2;
    double dx = w / 2 + r.range(-0.7, 0.7) * roomX - (minX + maxX) / 2 * scale;
    double dy = h / 2 + r.range(-0.7, 0.7) * roomY - (minY + maxY) / 2 * scale;
    if (s.corner == CornerProblem.cutOff) {
      // Push the bottom right corner a little out of the picture.
      final Corner c = raw[2];
      dx += w * 1.04 - (c.x * scale + dx);
      dy += math.max(0, h * 0.9 - (c.y * scale + dy));
    }
    return <Corner>[
      for (final Corner c in raw) (x: c.x * scale + dx, y: c.y * scale + dy),
    ];
  }

  Uint8List _background() {
    final Uint8List out = Uint8List(w * h * 3);
    final SeededRandom r = SeededRandom(s.seed ^ 0x77);
    final _Noise noise = _Noise(r);
    final double turn = r.range(-0.6, 0.6);
    final double cs = math.cos(turn), sn = math.sin(turn);
    final double tint = r.range(-10, 10);
    int at = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final double u = (x * cs - y * sn), v = (x * sn + y * cs);
        double red, green, blue;
        switch (s.background) {
          case SceneBackground.darkDesk:
            final double n = noise.at(u / 5, v / 5) * 10 + noise.at(u / 90, v / 90) * 14;
            red = 44 + n + tint;
            green = 42 + n;
            blue = 46 + n;
          case SceneBackground.whiteDesk:
            final double n = noise.at(u / 70, v / 70) * 6 + noise.at(u / 3, v / 3) * 2;
            red = 236 + n;
            green = 236 + n;
            blue = 232 + n + tint * 0.3;
          case SceneBackground.wood:
            final double wave = noise.at(u / 260, v / 18) * 7;
            final double grain = math.sin(v / 9 + wave) * 14 + noise.at(u / 60, v / 2.5) * 18;
            final double plank = (v / 210).floor().isEven ? 6 : -6;
            red = 152 + grain + plank + tint;
            green = 106 + grain * 0.8 + plank;
            blue = 66 + grain * 0.6 + plank;
          case SceneBackground.cloth:
            final bool a = (u / 46).floor().isEven, b = (v / 46).floor().isEven;
            final double base = a == b ? (a ? 225 : 60) : 140;
            final double weave = ((x + y) & 3) * 3 + noise.at(u / 4, v / 4) * 10;
            red = base * 0.95 + weave;
            green = base * 0.62 + weave;
            blue = base * 0.58 + weave + tint;
          case SceneBackground.clutter:
            final double n = noise.at(u / 40, v / 40) * 12;
            red = 120 + n;
            green = 116 + n;
            blue = 108 + n;
        }
        out[at++] = red.clamp(0, 255).toInt();
        out[at++] = green.clamp(0, 255).toInt();
        out[at++] = blue.clamp(0, 255).toInt();
      }
    }
    if (s.background == SceneBackground.clutter) _clutter(out, r);
    for (int i = 0; i < s.props; i++) {
      _prop(out, r);
    }
    return out;
  }

  /// Turned boxes in many colours, some of them paper-like.
  void _clutter(Uint8List out, SeededRandom r) {
    for (int i = 0; i < 26; i++) {
      final double cx = r.range(0, w.toDouble()), cy = r.range(0, h.toDouble());
      final double hw = r.range(20, w * 0.22), hh = r.range(8, h * 0.12);
      final double a = r.range(0, math.pi);
      final double cs = math.cos(a), sn = math.sin(a);
      final List<int> colour = r.nextInt(4) == 0
          ? <int>[238, 236, 230]
          : <int>[r.nextInt(256), r.nextInt(256), r.nextInt(256)];
      // A light box alone would be a page.
      if (!s.hasPage && colour[0] + colour[1] + colour[2] > 600) colour[2] = 40;
      final int reach = (hw + hh).ceil();
      for (int y = math.max(0, cy.toInt() - reach); y < math.min(h, cy.toInt() + reach); y++) {
        for (int x = math.max(0, cx.toInt() - reach); x < math.min(w, cx.toInt() + reach); x++) {
          final double dx = x - cx, dy = y - cy;
          if ((dx * cs + dy * sn).abs() > hw || (dy * cs - dx * sn).abs() > hh) continue;
          final int at = (y * w + x) * 3;
          for (int k = 0; k < 3; k++) {
            out[at + k] = colour[k];
          }
        }
      }
    }
  }

  /// A laptop, book or tray: a large box with a smaller one inside.
  void _prop(Uint8List out, SeededRandom r) {
    final int kind = r.nextInt(3);
    final List<List<int>> colours = <List<List<int>>>[
      <List<int>>[<int>[176, 178, 182], <int>[34, 35, 38]], // laptop
      <List<int>>[<int>[138, 40, 46], <int>[214, 176, 92]], // book
      <List<int>>[<int>[52, 70, 58], <int>[70, 92, 78]], // tray
    ][kind];
    final double hw = w * r.range(0.16, 0.3), hh = hw * r.range(0.6, 0.75);
    final double cx = r.range(0, w.toDouble()), cy = r.range(0, h.toDouble());
    final double a = r.range(-0.5, 0.5);
    final double cs = math.cos(a), sn = math.sin(a);
    final int reach = (hw + hh).ceil();
    for (int y = math.max(0, cy.toInt() - reach); y < math.min(h, cy.toInt() + reach); y++) {
      for (int x = math.max(0, cx.toInt() - reach); x < math.min(w, cx.toInt() + reach); x++) {
        final double dx = x - cx, dy = y - cy;
        final double u = (dx * cs + dy * sn).abs() / hw, v = (dy * cs - dx * sn).abs() / hh;
        if (u > 1 || v > 1) continue;
        final List<int> colour = colours[u < 0.86 && v < 0.8 ? 1 : 0];
        final int at = (y * w + x) * 3;
        for (int k = 0; k < 3; k++) {
          out[at + k] = colour[k];
        }
      }
    }
  }

  void _placePage(Uint8List out, Float64List m, List<Corner> corners) {
    final int pw = s.page.width, ph = s.page.height;
    double minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
    for (final Corner c in corners) {
      minX = math.min(minX, c.x);
      maxX = math.max(maxX, c.x);
      minY = math.min(minY, c.y);
      maxY = math.max(maxY, c.y);
    }
    final double grow = 26 + (maxY - minY) * s.curl.abs();
    final int y0 = math.max(0, (minY - grow).floor()), y1 = math.min(h, (maxY + grow).ceil());
    final int x0 = math.max(0, (minX - grow).floor()), x1 = math.min(w, (maxX + grow).ceil());
    // Width of one picture pixel on the page, for a soft edge.
    final double edge = 1 / math.max(80, math.min(maxX - minX, maxY - minY));

    // The folded corner, counted from the top right.
    final double ratio = ph / pw;
    double foldLine(double u, double v) =>
        s.fold <= 0 ? 1 : ((1 - u) + v * ratio - s.fold) / 1.42;

    double cover(double u, double v) {
      final double d = math.min(
        math.min(math.min(u, 1 - u), math.min(v, 1 - v)),
        foldLine(u, v),
      );
      return (d / edge + 0.5).clamp(0.0, 1.0);
    }

    for (int y = y0; y < y1; y++) {
      for (int x = x0; x < x1; x++) {
        final double q = m[6] * x + m[7] * y + 1;
        final double u = (m[0] * x + m[1] * y + m[2]) / q;
        // The bend is zero at the left and right edge, so corners stay put.
        final double v = (m[3] * x + m[4] * y + m[5]) / q -
            s.curl * math.sin(math.pi * u.clamp(0.0, 1.0));
        final int at = (y * w + x) * 3;
        final double c = cover(u, v);
        if (c < 1) {
          // Contact shadow: a real page lies a little above the desk.
          final double out1 = math.max(math.max(-u, u - 1), math.max(-v, v - 1));
          final double soft = (1 - out1 / (edge * 14)).clamp(0.0, 1.0);
          final double dark = 1 - 0.28 * soft * soft;
          for (int k = 0; k < 3; k++) {
            out[at + k] = (out[at + k] * dark).toInt();
          }
        }
        if (c <= 0) continue;
        final double fx = (u * pw - 0.5).clamp(0.0, pw - 1.001);
        final double fy = (v * ph - 0.5).clamp(0.0, ph - 1.001);
        final int ix = fx.toInt(), iy = fy.toInt();
        final double tx = fx - ix, ty = fy - iy;
        final int p = (iy * pw + ix) * 4;
        final int below = p + pw * 4;
        for (int k = 0; k < 3; k++) {
          final double top = page[p + k] * (1 - tx) + page[p + 4 + k] * tx;
          final double low = page[below + k] * (1 - tx) + page[below + 4 + k] * tx;
          double value = top * (1 - ty) + low * ty;
          if (s.contrast < 1) value = 205 + (value - 205) * s.contrast;
          // The flap that was folded over shows the back of the sheet.
          if (s.fold > 0 && u > 1 - s.fold && v * ratio < s.fold) value = 214;
          value *= s.paperTone;
          out[at + k] = (out[at + k] * (1 - c) + value * c).round();
        }
      }
    }
  }

  /// A finger that comes from outside and ends on one corner.
  void _finger(Uint8List out, List<Corner> corners) {
    final Corner tip = corners[s.seed % 4];
    double cx = 0, cy = 0;
    for (final Corner p in corners) {
      cx += p.x / 4;
      cy += p.y / 4;
    }
    final double away = math.sqrt(math.pow(tip.x - cx, 2) + math.pow(tip.y - cy, 2));
    final double ux = (tip.x - cx) / away, uy = (tip.y - cy) / away;
    final double radius = math.min(w, h) * 0.055;
    final double sx = tip.x - ux * radius * 0.4, sy = tip.y - uy * radius * 0.4;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final double t = math.max(0, (x - sx) * ux + (y - sy) * uy);
        final double dx = x - sx - t * ux, dy = y - sy - t * uy;
        final double d = math.sqrt(dx * dx + dy * dy) / radius;
        if (d > 1) continue;
        final double shade = 1 - 0.35 * d * d;
        final int at = (y * w + x) * 3;
        out[at] = (222 * shade).toInt();
        out[at + 1] = (170 * shade).toInt();
        out[at + 2] = (142 * shade).toInt();
      }
    }
  }

  Uint8List _light() {
    final Uint8List out = Uint8List(w * h);
    final SeededRandom r = SeededRandom(s.seed ^ 0x99);
    final double a = r.range(0, 2 * math.pi);
    final double cs = math.cos(a), sn = math.sin(a);
    final double b = r.range(0, 2 * math.pi);
    final double bc = math.cos(b), bs = math.sin(b);
    final double offset = r.range(-0.2, 0.2), soft = r.range(0.02, 0.09);
    int at = 0;
    for (int y = 0; y < h; y++) {
      final double ny = y / h - 0.5;
      for (int x = 0; x < w; x++) {
        final double nx = x / w - 0.5;
        final double slope = ((nx * cs + ny * sn) / 1.42 + 0.5).clamp(0.0, 1.0);
        double light = 1 - s.unevenLight * slope;
        if (s.shadow > 0) {
          final double t = ((nx * bc + ny * bs - offset) / soft + 0.5).clamp(0.0, 1.0);
          light *= 1 - s.shadow * t * t * (3 - 2 * t);
        }
        out[at++] = (light * 255).round();
      }
    }
    return out;
  }

  void _applyLight(Uint8List rgb, Uint8List light) {
    final List<double> gain = <double>[s.castRed / 255, 1 / 255, s.castBlue / 255];
    for (int i = 0; i < light.length; i++) {
      for (int k = 0; k < 3; k++) {
        final double v = _toLinear[rgb[i * 3 + k]] * light[i] * gain[k];
        rgb[i * 3 + k] = _toStored[(v * 4096).toInt().clamp(0, 4096)];
      }
    }
  }

  void _boxBlur(Uint8List p, int radius) {
    final int span = radius * 2 + 1;
    void pass(int lines, int length, int step, int lineStep) {
      final Uint8List row = Uint8List(length);
      for (int line = 0; line < lines; line++) {
        for (int k = 0; k < 3; k++) {
          final int base = line * lineStep + k;
          for (int i = 0; i < length; i++) {
            row[i] = p[base + i * step];
          }
          int sum = 0;
          for (int i = -radius; i <= radius; i++) {
            sum += row[i.clamp(0, length - 1)];
          }
          for (int i = 0; i < length; i++) {
            p[base + i * step] = (sum + radius) ~/ span;
            sum += row[math.min(length - 1, i + radius + 1)] - row[math.max(0, i - radius)];
          }
        }
      }
    }

    pass(h, w, 3, w * 3);
    pass(w, h, w * 3, 3);
  }

  void _noise(Uint8List p) {
    if (s.noise <= 0) return;
    final SeededRandom r = SeededRandom(s.seed ^ 0xAB);
    for (int i = 0; i < p.length; i += 3) {
      // Four 8-bit values added together are close to a bell curve.
      final int bits = r.next32();
      final int sum = (bits & 255) + ((bits >> 8) & 255) + ((bits >> 16) & 255) + (bits >> 24);
      final double n = (sum - 510) / 148 * s.noise;
      for (int k = 0; k < 3; k++) {
        p[i + k] = (p[i + k] + n + ((bits >> (k * 5)) & 3) - 1.5).round().clamp(0, 255);
      }
    }
  }
}

/// Smooth random surface between -1 and 1.
class _Noise {
  _Noise(SeededRandom r)
    : _grid = Float64List.fromList(<double>[
        for (int i = 0; i < 4096; i++) r.range(-1, 1),
      ]);
  final Float64List _grid;

  double at(double x, double y) {
    final int ix = x.floor(), iy = y.floor();
    double tx = x - ix, ty = y - iy;
    tx = tx * tx * (3 - 2 * tx);
    ty = ty * ty * (3 - 2 * ty);
    double g(int a, int b) => _grid[((b & 63) << 6) | (a & 63)];
    final double top = g(ix, iy) * (1 - tx) + g(ix + 1, iy) * tx;
    final double low = g(ix, iy + 1) * (1 - tx) + g(ix + 1, iy + 1) * tx;
    return top * (1 - ty) + low * ty;
  }
}

/// Eight numbers (and an implied 1) that map [from] onto [to].
Float64List _homography(List<Corner> from, List<Corner> to) {
  final List<List<double>> a = <List<double>>[];
  for (int i = 0; i < 4; i++) {
    final Corner p = from[i], q = to[i];
    a.add(<double>[p.x, p.y, 1, 0, 0, 0, -q.x * p.x, -q.x * p.y, q.x]);
    a.add(<double>[0, 0, 0, p.x, p.y, 1, -q.y * p.x, -q.y * p.y, q.y]);
  }
  for (int col = 0; col < 8; col++) {
    int best = col;
    for (int row = col + 1; row < 8; row++) {
      if (a[row][col].abs() > a[best][col].abs()) best = row;
    }
    final List<double> t = a[col];
    a[col] = a[best];
    a[best] = t;
    for (int row = 0; row < 8; row++) {
      if (row == col) continue;
      final double f = a[row][col] / a[col][col];
      for (int k = col; k < 9; k++) {
        a[row][k] -= f * a[col][k];
      }
    }
  }
  return Float64List.fromList(<double>[
    for (int i = 0; i < 8; i++) a[i][8] / a[i][i],
  ]);
}
