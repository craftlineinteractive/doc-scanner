import 'dart:math' as math;
import 'dart:typed_data';

import '../../../core/scan_engine/domain/edges/geometry.dart';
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
  late final PhotoLook? look = s.look;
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
    Uint8List rgb = look == null ? _background() : _desk(look!);
    Uint8List light = _light();
    List<Corner> corners = const <Corner>[];
    List<Corner>? other;
    if (s.hasPage) {
      if (s.secondPage) {
        other = _beside(_corners(turn: 3), first: false);
        _placePage(rgb, _toPage(other), other);
        corners = _beside(_corners(), first: true);
      } else {
        corners = _corners();
        if (look != null) _neighbours(rgb, corners);
      }
      _placePage(rgb, _toPage(corners), corners);
      if (s.corner == CornerProblem.covered) _finger(rgb, corners);
      if (look != null) _coverSides(rgb, corners);
    }
    _applyLight(rgb, light);
    for (int i = 0; i < 2 && s.blur > 0; i++) {
      _boxBlur(rgb, s.blur);
    }
    if (look case final PhotoLook k) {
      if (k.farBlur > 0) _blurOneEnd(rgb, k.farBlur);
      rgb = _throughLens(rgb, k.lens, 3);
      light = _throughLens(light, k.lens, 1);
      corners = corners.map((Corner c) => _seen(c, k.lens)).toList();
      other = other?.map((Corner c) => _seen(c, k.lens)).toList();
      if (k.sharpen > 0) _sharpen(rgb, k.sharpen);
    }
    _noise(rgb);
    if ((look?.colourBlocks ?? 0) > 0) _coarseColour(rgb, look!.colourBlocks);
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
      double left = u, right = 1 - u, top = v, bottom = 1 - v;
      if (look case final PhotoLook k) {
        final double across = math.sin(math.pi * u.clamp(0.0, 1.0));
        final double down = math.sin(math.pi * v.clamp(0.0, 1.0));
        left -= k.bow[0] * down;
        right -= k.bow[1] * down;
        top -= k.bow[2] * across;
        bottom -= k.bow[3] * across;
      }
      final double d = math.min(
        math.min(math.min(left, right), math.min(top, bottom)),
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
          double strength = 0.28;
          if (look case final PhotoLook k) {
            strength =
                k.edgeShade[out1 == -u ? 0 : (out1 == u - 1 ? 1 : (out1 == -v ? 2 : 3))];
          }
          final double dark = 1 - strength * soft * soft;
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
          value *= s.paperTone * (look?.paper[k] ?? 1);
          out[at + k] = (out[at + k] * (1 - c) + value * c).round().clamp(0, 255);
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
    final double e = (look?.exposure ?? 1) / 255;
    final List<double> gain = <double>[s.castRed * e, e, s.castBlue * e];
    if ((look?.glare ?? 0) > 0) {
      _lightWithGlare(rgb, light, gain);
      return;
    }
    for (int i = 0; i < light.length; i++) {
      for (int k = 0; k < 3; k++) {
        final double v = _toLinear[rgb[i * 3 + k]] * light[i] * gain[k];
        rgb[i * 3 + k] = _toStored[(v * 4096).toInt().clamp(0, 4096)];
      }
    }
  }

  /// A lamp mirrored in a smooth table or glossy paper adds white light.
  void _lightWithGlare(Uint8List rgb, Uint8List light, List<double> gain) {
    final SeededRandom r = SeededRandom(s.seed ^ 0x61);
    final double cx = r.range(0.1, 0.9) * w, cy = r.range(0.1, 0.9) * h;
    final double rx = r.range(0.08, 0.3) * w, ry = r.range(0.08, 0.3) * h;
    for (int i = 0; i < light.length; i++) {
      final double dx = (i % w - cx) / rx, dy = (i ~/ w - cy) / ry;
      final double more = look!.glare * math.exp(-(dx * dx + dy * dy)) * 0.5;
      for (int k = 0; k < 3; k++) {
        final double v = _toLinear[rgb[i * 3 + k]] * light[i] * gain[k] + more;
        rgb[i * 3 + k] = _toStored[(v * 4096).toInt().clamp(0, 4096)];
      }
    }
  }

  /// A desk in one colour with grain and streaks, and what is behind its edge.
  Uint8List _desk(PhotoLook k) {
    final Uint8List out = Uint8List(w * h * 3);
    final SeededRandom r = SeededRandom(s.seed ^ 0x77);
    final _Noise noise = _Noise(r);
    final double turn = r.range(-0.6, 0.6);
    final double cs = math.cos(turn), sn = math.sin(turn);
    final double tc = math.cos(k.tableTurn), ts = math.sin(k.tableTurn);
    final double lean = r.range(-0.25, 0.25);
    final double lc = math.cos(k.tableTurn + 1.5708 + lean);
    final double ls = math.sin(k.tableTurn + 1.5708 + lean);
    final double reach = math.min(w, h).toDouble();
    final double band = r.range(2, 16);
    int at = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final double dx = x - w / 2, dy = y - h / 2;
        // How far beyond the end of the desk, in pixels.
        double past = -1;
        switch (k.table) {
          case TableEdge.none:
            break;
          case TableEdge.straight:
            past = dx * tc + dy * ts - (tc.abs() * w + ts.abs() * h) * k.tableAt;
          case TableEdge.corner:
            past = math.max(
              dx * tc + dy * ts - (tc.abs() * w + ts.abs() * h) * k.tableAt,
              dx * lc + dy * ls - (lc.abs() * w + ls.abs() * h) * k.tableAt,
            );
          case TableEdge.round:
            final double big = reach * 1.1;
            final double ox = dx + tc * (big - reach * k.tableAt * 1.25);
            final double oy = dy + ts * (big - reach * k.tableAt * 1.25);
            past = math.sqrt(ox * ox + oy * oy) - big;
        }
        final double u = x * cs - y * sn, v = x * sn + y * cs;
        double n = noise.at(u / 2.6, v / 2.6) * k.grain + noise.at(u / 160, v / 160) * 5;
        if (k.streaks > 0) {
          final double wave = noise.at(u / 260, v / 40) * 6;
          n += (math.sin(v / 13 + wave) * 0.4 + noise.at(u / 90, v / 4)) * k.streaks * 0.6;
        }
        final List<int> c = past > 0 ? k.floor : k.desk;
        if (past > 0) {
          // The side of the table top, then the floor.
          n = past < band ? -14 : noise.at(u / 30, v / 30) * 9 + noise.at(u / 3, v / 3) * 4;
        }
        for (int j = 0; j < 3; j++) {
          out[at++] = (c[j] + n).round().clamp(0, 255);
        }
      }
    }
    if (s.background == SceneBackground.clutter && s.group == SceneGroup.clutter) {
      _clutter(out, r);
    }
    for (int i = 0; i < s.props; i++) {
      _prop(out, r);
    }
    return out;
  }

  void _fillShape(Uint8List out, List<Corner> q, int Function(double, double, int) colour) {
    final Float64List m = _toPage(q);
    double minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
    for (final Corner c in q) {
      minX = math.min(minX, c.x);
      maxX = math.max(maxX, c.x);
      minY = math.min(minY, c.y);
      maxY = math.max(maxY, c.y);
    }
    for (int y = math.max(0, minY.floor()); y < math.min(h, maxY.ceil()); y++) {
      for (int x = math.max(0, minX.floor()); x < math.min(w, maxX.ceil()); x++) {
        final double d = m[6] * x + m[7] * y + 1;
        final double u = (m[0] * x + m[1] * y + m[2]) / d;
        final double v = (m[3] * x + m[4] * y + m[5]) / d;
        if (u < 0 || v < 0 || u > 1 || v > 1) continue;
        for (int k = 0; k < 3; k++) {
          out[(y * w + x) * 3 + k] = colour(u, v, k);
        }
      }
    }
  }

  static List<Corner> _box(double cx, double cy, double hw, double hh, double turn) {
    final double cs = math.cos(turn), sn = math.sin(turn);
    return <Corner>[
      for (final (double a, double b) in const <(double, double)>[
        (-1, -1), (1, -1), (1, 1), (-1, 1), //
      ])
        (x: cx + a * hw * cs - b * hh * sn, y: cy + a * hw * sn + b * hh * cs),
    ];
  }

  /// Sheets that the photo cuts off or the page lies on, with lines of print.
  void _neighbours(Uint8List out, List<Corner> page) {
    final SeededRandom r = SeededRandom(s.seed ^ 0x1D);
    double cx = 0, cy = 0;
    for (final Corner p in page) {
      cx += p.x / 4;
      cy += p.y / 4;
    }
    for (int i = 0; i < look!.neighbours; i++) {
      final double tone = r.range(0.86, 1);
      // About the size of the page, so that it never frames the page.
      final double hw = math.sqrt(areaOf(page) / 5.6) * r.range(0.85, 1.05);
      final double hh = hw * r.range(1.2, 1.45);
      final List<Corner> q;
      if (r.nextInt(2) == 0) {
        final double a = r.range(0, 2 * math.pi);
        q = _box(
          w / 2 + math.cos(a) * w * 0.72, h / 2 + math.sin(a) * h * 0.66, //
          hw, hh, r.range(-0.7, 0.7),
        );
      } else {
        // Sticks out from under the page on one side.
        final Corner a = page[r.nextInt(4)];
        q = _box(
          cx + (a.x - cx) * 0.55, cy + (a.y - cy) * 0.55, //
          hw, hh, r.range(-0.5, 0.5),
        );
      }
      final double lines = r.range(24, 60);
      _fillShape(out, q, (double u, double v, int k) {
        final bool print =
            u > 0.1 && u < 0.9 && v > 0.08 && v < 0.92 && (v * lines) % 1 < 0.35;
        return (252 * tone * look!.paper[k] * (print ? 0.72 : 1)).round().clamp(0, 255);
      });
    }
  }

  /// Pens, cards and fingers across a side of the page.
  void _coverSides(Uint8List out, List<Corner> page) {
    final SeededRandom r = SeededRandom(s.seed ^ 0x2F);
    for (int i = 0; i < look!.covers; i++) {
      final int side = r.nextInt(4);
      final Corner a = page[side], b = page[(side + 1) % 4];
      final double t = r.range(0.2, 0.8);
      final double cx = a.x + (b.x - a.x) * t, cy = a.y + (b.y - a.y) * t;
      final double length = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
      final double across = math.atan2(b.y - a.y, b.x - a.x) + 1.5708;
      final int kind = r.nextInt(3);
      final List<int> colour = kind == 0
          ? <int>[214, 164, 138]
          : <int>[r.nextInt(230), r.nextInt(230), r.nextInt(230)];
      final double hw = length * (kind == 2 ? r.range(0.08, 0.16) : r.range(0.12, 0.3));
      final double hh = length * (kind == 1 ? 0.016 : (kind == 0 ? 0.035 : r.range(0.05, 0.1)));
      _fillShape(
        out,
        _box(cx, cy, hw, hh, across + r.range(-0.6, 0.6)),
        (double u, double v, int k) =>
            (colour[k] * (1 - 0.25 * (v - 0.4) * (v - 0.4) * 4)).round().clamp(0, 255),
      );
    }
  }

  void _blurOneEnd(Uint8List rgb, int radius) {
    final Uint8List soft = Uint8List.fromList(rgb);
    _boxBlur(soft, radius);
    _boxBlur(soft, radius);
    final double a = SeededRandom(s.seed ^ 0x44).range(0, 2 * math.pi);
    final double cs = math.cos(a) / w * 2, sn = math.sin(a) / h * 2;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final double t = ((x - w / 2) * cs + (y - h / 2) * sn).clamp(0.0, 1.0);
        final int at = (y * w + x) * 3;
        for (int k = at; k < at + 3; k++) {
          rgb[k] = (rgb[k] + (soft[k] - rgb[k]) * t).round();
        }
      }
    }
  }

  double get _far => (w * w + h * h) / 4;

  /// Where a point lands behind the lens.
  Corner _seen(Corner c, double bend) {
    final double dx = c.x - (w - 1) / 2, dy = c.y - (h - 1) / 2;
    double k = 1;
    for (int i = 0; i < 8; i++) {
      k = 1 / (1 + bend * (dx * dx + dy * dy) * k * k / _far);
    }
    return (x: (w - 1) / 2 + dx * k, y: (h - 1) / 2 + dy * k);
  }

  Uint8List _throughLens(Uint8List p, double bend, int channels) {
    final Uint8List out = Uint8List(p.length);
    final double mx = (w - 1) / 2, my = (h - 1) / 2;
    int at = 0;
    for (int y = 0; y < h; y++) {
      final double dy = y - my;
      for (int x = 0; x < w; x++) {
        final double dx = x - mx;
        final double k = 1 + bend * (dx * dx + dy * dy) / _far;
        final double sx = (mx + dx * k).clamp(0.0, w - 1.001);
        final double sy = (my + dy * k).clamp(0.0, h - 1.001);
        final int ix = sx.toInt(), iy = sy.toInt();
        final double tx = sx - ix, ty = sy - iy;
        final int a = (iy * w + ix) * channels, b = a + w * channels;
        for (int c = 0; c < channels; c++) {
          out[at++] =
              ((p[a + c] * (1 - tx) + p[a + channels + c] * tx) * (1 - ty) +
                      (p[b + c] * (1 - tx) + p[b + channels + c] * tx) * ty)
                  .round();
        }
      }
    }
    return out;
  }

  void _sharpen(Uint8List p, double amount) {
    final Uint8List soft = Uint8List.fromList(p);
    _boxBlur(soft, 1);
    for (int i = 0; i < p.length; i++) {
      p[i] = (p[i] + (p[i] - soft[i]) * amount).round().clamp(0, 255);
    }
  }

  /// Keeps brightness sharp and averages colour over blocks of 16 pixels.
  void _coarseColour(Uint8List p, double amount) {
    const int block = 16;
    for (int y0 = 0; y0 < h; y0 += block) {
      for (int x0 = 0; x0 < w; x0 += block) {
        final int y1 = math.min(h, y0 + block), x1 = math.min(w, x0 + block);
        double red = 0, blue = 0;
        for (int y = y0; y < y1; y++) {
          for (int x = x0; x < x1; x++) {
            final int i = (y * w + x) * 3;
            final double l = 0.299 * p[i] + 0.587 * p[i + 1] + 0.114 * p[i + 2];
            red += p[i] - l;
            blue += p[i + 2] - l;
          }
        }
        final int n = (y1 - y0) * (x1 - x0);
        red /= n;
        blue /= n;
        for (int y = y0; y < y1; y++) {
          for (int x = x0; x < x1; x++) {
            final int i = (y * w + x) * 3;
            final double l = 0.299 * p[i] + 0.587 * p[i + 1] + 0.114 * p[i + 2];
            final double a = (p[i] - l) * (1 - amount) + red * amount;
            final double b = (p[i + 2] - l) * (1 - amount) + blue * amount;
            p[i] = (l + a).round().clamp(0, 255);
            p[i + 1] = (l - (0.299 * a + 0.114 * b) / 0.587).round().clamp(0, 255);
            p[i + 2] = (l + b).round().clamp(0, 255);
          }
        }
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
