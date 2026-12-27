import 'dart:math' as math;
import 'dart:typed_data';

import 'page_look.dart';
import 'paper_map.dart';

/// Changes [pixels] (three bytes each) to [look], using the paper of [map].
///
/// [blueFirst] is the byte order of the image library. The page is worked on
/// row by row, so only a few rows of extra memory are needed.
void paintLook(
  Uint8List pixels,
  int width,
  int height,
  PaperMap map,
  PageLook look, {
  bool blueFirst = false,
}) {
  if (look.changesNothing || width == 0 || height == 0) return;
  final LookPainter painter = LookPainter(
    pixels,
    width,
    height,
    map,
    look,
    blueFirst: blueFirst,
  );
  for (int y = 0; y < height; y++) {
    painter.row(y);
  }
}

/// Paints one row after the other, so the work can be stopped in between.
class LookPainter {
  LookPainter(
    this.pixels,
    this.width,
    this.height,
    this.map,
    this.look, {
    bool blueFirst = false,
  }) : _red = blueFirst ? 2 : 0,
       _paper = Float32List(map.columns * 3 + 3),
       _picture = Float32List(map.columns + 1),
       _depths = Float32List(map.columns + 1),
       _ink = blackInk(map.inkLevel, look.filter),
       _near = 3 * math.max(0.012, map.noise),
       _rows = List<Float32List>.generate(3, (_) => Float32List(width * 3)),
       _light = List<Float32List>.generate(3, (_) => Float32List(width + 2)),
       _calm = List<Float32List>.generate(3, (_) => Float32List(width)),
       _deep = List<Float32List>.generate(3, (_) => Float32List(width)) {
    _at = Int32List(width);
    _part = Float32List(width);
    for (int x = 0; x < width; x++) {
      final double p = ((x + 0.5) / width * map.columns - 0.5)
          .clamp(0, map.columns - 1)
          .toDouble();
      _at[x] = p.toInt();
      _part[x] = p - p.toInt();
    }
    _toned(0, 0);
    _toned(math.min(1, height - 1), 1);
    _copy(0, 2);
  }

  final Uint8List pixels;
  final int width;
  final int height;
  final PaperMap map;
  final PageLook look;
  final int _red;

  /// Paper and pictures along the current row of the page.
  final Float32List _paper;
  final Float32List _picture;
  final Float32List _depths;

  /// How much print is darkened, and how far paper may vary.
  final double _ink;
  final double _near;

  /// Three rows of the result before sharpening, kept in turn, with their
  /// brightness and how much each pixel belongs to a picture.
  final List<Float32List> _rows;
  final List<Float32List> _light;
  final List<Float32List> _calm;

  /// How dark the print around each pixel is.
  final List<Float32List> _deep;
  late final Int32List _at;
  late final Float32List _part;

  static const double _mostLight = 4.5;

  /// Dot pattern for pictures in black and white.
  static const List<int> _dots = <int>[
    0,
    8,
    2,
    10,
    12,
    4,
    14,
    6,
    3,
    11,
    1,
    9,
    15,
    7,
    13,
    5,
  ];

  static double blackInk(double level, PageFilter filter) {
    const double white = PaperMap.white;
    final (double goal, double most) = switch (filter) {
      PageFilter.vivid => (18, 1.8),
      _ => (35, 1.5),
    };
    return ((white - goal) / math.max(40, white - level)).clamp(1.0, most);
  }

  void _copy(int from, int to) {
    _rows[to].setAll(0, _rows[from]);
    _light[to].setAll(0, _light[from]);
    _calm[to].setAll(0, _calm[from]);
    _deep[to].setAll(0, _deep[from]);
  }

  /// Row [y] with even light, white paper and stronger print, into [slot].
  void _toned(int y, int slot) {
    final int nx = map.columns;
    final double p = ((y + 0.5) / height * map.rows - 0.5)
        .clamp(0, map.rows - 1)
        .toDouble();
    final int r0 = p.toInt(), r1 = math.min(map.rows - 1, r0 + 1);
    final double low = p - r0;
    for (int i = 0; i < nx * 3; i++) {
      _paper[i] =
          map.paper[r0 * nx * 3 + i] * (1 - low) +
          map.paper[r1 * nx * 3 + i] * low;
    }
    for (int i = 0; i < nx; i++) {
      _picture[i] =
          map.picture[r0 * nx + i] * (1 - low) + map.picture[r1 * nx + i] * low;
      _depths[i] =
          map.depth[r0 * nx + i] * (1 - low) + map.depth[r1 * nx + i] * low;
    }
    for (int k = 0; k < 3; k++) {
      _paper[nx * 3 + k] = _paper[nx * 3 - 3 + k];
    }
    _picture[nx] = _picture[nx - 1];
    _depths[nx] = _depths[nx - 1];

    final Float32List out = _rows[slot],
        light = _light[slot],
        calm = _calm[slot],
        deep = _deep[slot];
    final (double tr, double tg, double tb) = map.tint;
    final double tl = 0.299 * tr + 0.587 * tg + 0.114 * tb;
    const double white = PaperMap.white;
    final double wr = white * tr, wg = white * tg, wb = white * tb;
    final int red = _red, blue = 2 - _red;
    final bool vivid = look.filter == PageFilter.vivid;
    final double nearFrom = _near, nearTo = _near * 2 + 0.03;
    int q = y * width * 3;
    for (int x = 0, o = 0; x < width; x++, o += 3, q += 3) {
      final int c = _at[x] * 3;
      final double f = _part[x], e = 1 - f;
      final double pr = _paper[c] * e + _paper[c + 3] * f;
      final double pg = _paper[c + 1] * e + _paper[c + 4] * f;
      final double pb = _paper[c + 2] * e + _paper[c + 5] * f;
      final double m = _picture[_at[x]] * e + _picture[_at[x] + 1] * f;
      // Never darker. A very deep shadow is not opened all the way, but it
      // loses its colour.
      double lr = pr >= wr ? 1 : wr / pr,
          lg = pg >= wg ? 1 : wg / pg,
          lb = pb >= wb ? 1 : wb / pb;
      final double highest = lr > lg
          ? (lr > lb ? lr : lb)
          : (lg > lb ? lg : lb);
      if (highest > _mostLight) {
        final double less = _mostLight / highest;
        lr *= less;
        lg *= less;
        lb *= less;
      }
      double r = pixels[q + red] * lr;
      double g = pixels[q + 1] * lg;
      double b = pixels[q + blue] * lb;

      // How far each colour is below the paper.
      final double dr = (wr - r) / wr, dg = (wg - g) / wg, db = (wb - b) / wb;
      double most = dr > dg ? dr : dg, least = dr < dg ? dr : dg;
      if (db > most) most = db;
      if (db < least) least = db;
      final double coloured = most - least;
      double k = 1;
      if (most > 0) {
        // Grain and wrinkles of the paper go, faint pencil stays.
        final double t = most >= nearTo
            ? 1
            : (most <= nearFrom ? 0 : (most - nearFrom) / (nearTo - nearFrom));
        k = 0.25 + 0.75 * t * t * (3 - 2 * t);
        // Print gets darker; stamps, markers and pictures much less.
        final double plain = coloured > 0.25 ? 0 : 1 - coloured * 4;
        k *= 1 + (_ink - 1) * (0.25 + 0.75 * plain) * (1 - 0.85 * m);
        k = k * (1 - m) + m * (1 + (_ink - 1) * 0.1);
      }
      r = wr - (wr - r) * k;
      g = wg - (wg - g) * k;
      b = wb - (wb - b) * k;
      if (vivid) {
        final double l = 0.299 * r + 0.587 * g + 0.114 * b;
        final double s = 1 + 0.3 * (1 - 0.5 * m);
        // Stronger colours, but the paper itself does not get more coloured.
        final double pr = l * tr / tl, pg = l * tg / tl, pb = l * tb / tl;
        r = pr + (r - pr) * s;
        g = pg + (g - pg) * s;
        b = pb + (b - pb) * s;
      }
      out[o] = r;
      out[o + 1] = g;
      out[o + 2] = b;
      light[x + 1] = 0.299 * r + 0.587 * g + 0.114 * b;
      calm[x] = m;
      deep[x] = (_depths[_at[x]] * e + _depths[_at[x] + 1] * f) * _ink;
    }
    light[0] = light[1];
    light[width + 1] = light[width];
  }

  /// Finishes row [y]; call it once for each row from the top. Rows y - 1, y and y + 1 must be toned.
  void row(int y) {
    final int here = y % 3, above = (y + 2) % 3, below = (y + 1) % 3;
    if (y > 0) {
      if (y + 1 < height) {
        _toned(y + 1, below);
      } else {
        _copy(here, below);
      }
    }
    final Float32List a = _light[above], h = _light[here], u = _light[below];
    final Float32List rgb = _rows[here], calm = _calm[here], deep = _deep[here];
    final bool grey = look.filter == PageFilter.grey;
    final bool two = look.filter == PageFilter.blackWhite;
    final double strength = look.strength;
    final (double tr, double tg, double tb) = map.tint;
    final double top = PaperMap.white * (0.299 * tr + 0.587 * tg + 0.114 * tb);
    // Print starts well above the grain of the paper.
    final double from = top * (1 - math.max(0.045, _near * 1.2));
    final double full = top * (1 - math.max(0.2, _near * 1.2 + 0.14));
    int q = y * width * 3;
    for (int x = 1, o = 0; x <= width; x++, o += 3, q += 3) {
      final double v = h[x];
      final double sides = a[x] + u[x] + h[x - 1] + h[x + 1];
      final double corners = a[x - 1] + a[x + 1] + u[x - 1] + u[x + 1];
      double r, g, b;
      if (two) {
        final double soft = (v * 4 + sides * 2 + corners) / 16;
        // A dark dot alone in white is dirt or noise.
        // Beside dark print only what is dark itself counts, so letters do not
        // grow; faint print on its own is kept.
        final double d = deep[x - 1] > 1 ? 1 : deep[x - 1];
        final double darkest = full < top * (1 - 0.58 * d)
            ? full
            : top * (1 - 0.58 * d);
        final double lightest = from < top * (1 - 0.3 * d)
            ? from
            : top * (1 - 0.3 * d);
        double t = (v - darkest) / (lightest - darkest);
        final double around = (sides * 2 + corners) / 12;
        if (soft > from || around > from) t = 1;
        final double m = calm[x - 1];
        if (m > 0.5) {
          // Pictures as dots; light and dark parts stay plain, so print on a
          // coloured field can be read.
          final double grey = (v / top - 0.3) / 0.45;
          t = grey * 16 > _dots[(y & 3) * 4 + ((x - 1) & 3)] + 0.5 ? 1 : 0;
        }
        r = g = b = t <= 0 ? 0 : (t >= 1 ? 255 : 255 * t);
      } else {
        // Sharper, but never beyond the lightest and darkest neighbour, so no
        // bright or dark seams appear.
        final double mean = (sides + corners + v) / 9;
        double add = (v - mean) * 0.7 * (1 - 0.6 * calm[x - 1]);
        if (add > 2 || add < -2) {
          double low = v, high = v;
          for (final Float32List n in <Float32List>[a, h, u]) {
            for (int i = x - 1; i <= x + 1; i++) {
              if (n[i] < low) low = n[i];
              if (n[i] > high) high = n[i];
            }
          }
          if (v + add < low) add = low - v;
          if (v + add > high) add = high - v;
        } else {
          add = 0;
        }
        if (grey) {
          r = g = b = v + add;
        } else {
          r = rgb[o] + add;
          g = rgb[o + 1] + add;
          b = rgb[o + 2] + add;
        }
      }
      if (strength < 1) {
        r = pixels[q + _red] * (1 - strength) + r * strength;
        g = pixels[q + 1] * (1 - strength) + g * strength;
        b = pixels[q + 2 - _red] * (1 - strength) + b * strength;
      }
      pixels[q + _red] = _byte(r);
      pixels[q + 1] = _byte(g);
      pixels[q + 2 - _red] = _byte(b);
    }
  }

  static int _byte(double v) =>
      v <= 0 ? 0 : (v >= 255 ? 255 : (v + 0.5).toInt());
}
