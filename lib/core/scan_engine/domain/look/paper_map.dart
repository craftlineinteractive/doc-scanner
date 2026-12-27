import 'dart:math' as math;
import 'dart:typed_data';

/// Longest side of the copy from which the paper is worked out.
const int kPaperMapSide = 640;

/// What the empty paper looks like at every place of a page: the light on it,
/// including shadows, and its colour.
///
/// Worked out from a small copy and used on the page at any size, so a preview
/// and the full page get the same treatment.
class PaperMap {
  PaperMap._(
    this.columns,
    this.rows,
    this.paper,
    this.picture,
    this.depth,
    this.tint,
    this.inkLevel,
    this.noise,
  );

  /// Size of one cell in pixels of the small copy.
  static const int _cell = 8;

  /// Size of one cell of the finished map.
  static const int _fine = 2;

  /// Brightness paper is brought to.
  static const double white = 246;

  final int columns;
  final int rows;

  /// Red, green, blue of the paper in each cell, as if nothing were on it.
  final Float32List paper;

  /// 1 where a picture or a dark area covers the paper, 0 on paper with print.
  final Float32List picture;

  /// How dark the darkest print nearby is, 0 for none, 1 for black.
  final Float32List depth;

  /// Colour the paper should have: white, or its own colour when it is
  /// clearly coloured. The brightest channel is 1.
  final (double, double, double) tint;

  /// Brightness of the darkest print once the paper is white.
  final double inkLevel;

  /// How much empty paper varies, as a share of its brightness.
  final double noise;

  /// Works out the map from [width] by [height] pixels of red, green, blue.
  ///
  /// With [keepsTint] pale coloured paper keeps its colour too. Without it only
  /// clearly coloured paper does, because pale colour is mostly the light.
  factory PaperMap.of(
    Uint8List rgb,
    int width,
    int height, {
    bool keepsTint = false,
  }) {
    final int nx = math.max(1, width ~/ _cell),
        ny = math.max(1, height ~/ _cell);
    final int n = nx * ny;
    final Float32List colour = Float32List(n * 3), light = Float32List(n);
    final Float32List spread = Float32List(n);
    final Int32List counts = Int32List(256);
    for (int cy = 0; cy < ny; cy++) {
      final int y0 = cy * height ~/ ny, y1 = (cy + 1) * height ~/ ny;
      for (int cx = 0; cx < nx; cx++) {
        final int x0 = cx * width ~/ nx, x1 = (cx + 1) * width ~/ nx;
        counts.fillRange(0, 256, 0);
        int all = 0;
        for (int y = y0; y < y1; y++) {
          for (int p = (y * width + x0) * 3, x = x0; x < x1; x++, p += 3) {
            counts[_light(rgb[p], rgb[p + 1], rgb[p + 2])]++;
            all++;
          }
        }
        int level(double share) {
          int left = (all * share).ceil(), v = 0;
          while (v < 255 && (left -= counts[v]) > 0) {
            v++;
          }
          return v;
        }

        // The brighter part of a cell is the paper between the print.
        final int from = level(0.6), top = level(0.9);
        double r = 0, g = 0, b = 0;
        int used = 0;
        for (int y = y0; y < y1; y++) {
          for (int p = (y * width + x0) * 3, x = x0; x < x1; x++, p += 3) {
            if (_light(rgb[p], rgb[p + 1], rgb[p + 2]) < from) continue;
            r += rgb[p];
            g += rgb[p + 1];
            b += rgb[p + 2];
            used++;
          }
        }
        final int at = cy * nx + cx;
        colour[at * 3] = r / used;
        colour[at * 3 + 1] = g / used;
        colour[at * 3 + 2] = b / used;
        light[at] = (0.299 * r + 0.587 * g + 0.114 * b) / used;
        spread[at] = (top - from).toDouble();
      }
    }

    final (double u, double v) = _paperHue(colour, light, spread, n);
    final Uint8List isPaper = _findPaper(colour, light, spread, nx, ny, u, v);
    final Float32List paper = _fill(colour, isPaper, nx, ny);
    final Float32List picture = Float32List(n);
    for (int i = 0; i < n; i++) {
      if (isPaper[i] == 0) picture[i] = 1;
    }
    _soften(picture, nx, ny, 1);

    final (double, double, double) tint = _tint(
      paper,
      isPaper,
      n,
      keepsTint ? (0.03, 0.07) : (0.22, 0.32),
    );
    final (double ink, double noise) = _levels(
      rgb,
      width,
      height,
      paper,
      isPaper,
      spread,
      nx,
      ny, //
    );
    final int fx = math.max(1, width ~/ _fine),
        fy = math.max(1, height ~/ _fine);
    final Float32List seen = _means(rgb, width, height, fx, fy);
    final Float32List depth = Float32List.fromList(seen);
    final Float32List fine = _followEdges(seen, paper, nx, ny, fx, fy);
    for (int i = 0; i < depth.length; i++) {
      final double p =
          0.299 * fine[i * 3] +
          0.587 * fine[i * 3 + 1] +
          0.114 * fine[i * 3 + 2];
      depth[i] = (1 - depth[i] / math.max(1, p)).clamp(0.0, 1.0);
    }
    _extreme(depth, fx, fy, 2, largest: true);
    _soften(depth, fx, fy, 1);
    return PaperMap._(
      fx,
      fy,
      fine,
      _larger(picture, 1, nx, ny, fx, fy),
      depth, //
      tint,
      ink,
      noise, //
    );
  }

  /// [v] with [n] values for each cell, on the finer grid.
  static Float32List _larger(
    Float32List v,
    int n,
    int nx,
    int ny,
    int fx,
    int fy,
  ) {
    final Float32List out = Float32List(fx * fy * n);
    for (int y = 0; y < fy; y++) {
      final double p = ((y + 0.5) / fy * ny - 0.5).clamp(0, ny - 1).toDouble();
      final int y0 = p.toInt(), y1 = math.min(ny - 1, y0 + 1);
      for (int x = 0; x < fx; x++) {
        final double q = ((x + 0.5) / fx * nx - 0.5)
            .clamp(0, nx - 1)
            .toDouble();
        final int x0 = q.toInt(), x1 = math.min(nx - 1, x0 + 1);
        for (int k = 0; k < n; k++) {
          final double a =
              v[(y0 * nx + x0) * n + k] * (1 - q + x0) +
              v[(y0 * nx + x1) * n + k] * (q - x0);
          final double b =
              v[(y1 * nx + x0) * n + k] * (1 - q + x0) +
              v[(y1 * nx + x1) * n + k] * (q - x0);
          out[(y * fx + x) * n + k] = a * (1 - p + y0) + b * (p - y0);
        }
      }
    }
    return out;
  }

  /// Mean brightness of the photo on the finer grid.
  static Float32List _means(
    Uint8List rgb,
    int width,
    int height,
    int fx,
    int fy,
  ) {
    final Float32List light = Float32List(fx * fy);
    for (int y = 0; y < fy; y++) {
      final int y0 = y * height ~/ fy, y1 = (y + 1) * height ~/ fy;
      for (int x = 0; x < fx; x++) {
        final int x0 = x * width ~/ fx, x1 = (x + 1) * width ~/ fx;
        int sum = 0;
        for (int j = y0; j < y1; j++) {
          for (int i = x0; i < x1; i++) {
            final int p = (j * width + i) * 3;
            sum += _light(rgb[p], rgb[p + 1], rgb[p + 2]);
          }
        }
        light[y * fx + x] = sum / ((y1 - y0) * (x1 - x0));
      }
    }
    return light;
  }

  /// The paper on a finer grid. Where its light jumps, at the edge of a hard
  /// shadow, it follows the photo itself with the print closed over; otherwise
  /// the edge would show as a dark band and hide the print there.
  static Float32List _followEdges(
    Float32List light,
    Float32List paper,
    int nx,
    int ny,
    int fx,
    int fy, //
  ) {
    final int n = nx * ny;
    final Float32List low = Float32List(n),
        high = Float32List(n),
        jump = Float32List(n);
    double at(int x, int y) {
      final int i = (y.clamp(0, ny - 1) * nx + x.clamp(0, nx - 1)) * 3;
      return 0.299 * paper[i] + 0.587 * paper[i + 1] + 0.114 * paper[i + 2];
    }

    bool any = false;
    for (int y = 0; y < ny; y++) {
      for (int x = 0; x < nx; x++) {
        double least = double.infinity, most = 1;
        for (int dy = -2; dy <= 2; dy++) {
          for (int dx = -2; dx <= 2; dx++) {
            final double v = at(x + dx, y + dy);
            if (v < least) least = v;
            if (v > most) most = v;
          }
        }
        final int i = y * nx + x;
        low[i] = least * 0.95;
        high[i] = most * 1.03;
        jump[i] = smooth(1.08, 1.2, most / math.max(1, least));
        any = any || jump[i] > 0;
      }
    }
    final Float32List out = _larger(paper, 3, nx, ny, fx, fy);
    if (!any) return out;

    // Closing keeps a step where it is and fills lines thinner than the window.
    _extreme(light, fx, fy, 3, largest: true);
    _extreme(light, fx, fy, 3, largest: false);
    final Float32List part = _larger(jump, 1, nx, ny, fx, fy);
    for (int i = 0; i < part.length; i++) {
      if (part[i] <= 0) continue;
      final int cell = (i ~/ fx * ny ~/ fy) * nx + i % fx * nx ~/ fx;
      final double have = math.max(
        1,
        0.299 * out[i * 3] + 0.587 * out[i * 3 + 1] + 0.114 * out[i * 3 + 2],
      );
      final double by =
          1 + (light[i].clamp(low[cell], high[cell]) / have - 1) * part[i];
      for (int k = 0; k < 3; k++) {
        out[i * 3 + k] *= by;
      }
    }
    return out;
  }

  /// Largest or smallest value within [reach], along rows and then columns.
  static void _extreme(
    Float32List v,
    int nx,
    int ny,
    int reach, {
    required bool largest,
  }) {
    final Float32List t = Float32List(v.length);
    void pass(
      Float32List from,
      Float32List to,
      int step,
      int length,
      int count,
      int next,
    ) {
      for (int line = 0; line < count; line++) {
        for (int k = 0; k < length; k++) {
          double best = from[line * next + k * step];
          for (
            int j = math.max(0, k - reach);
            j <= math.min(length - 1, k + reach);
            j++
          ) {
            final double o = from[line * next + j * step];
            if (largest ? o > best : o < best) best = o;
          }
          to[line * next + k * step] = best;
        }
      }
    }

    pass(v, t, 1, nx, ny, nx);
    pass(t, v, nx, ny, nx, 1);
  }

  static int _light(int r, int g, int b) => (r * 77 + g * 150 + b * 29) >> 8;

  /// Share of red and of blue in the paper: the most common one among bright
  /// calm cells.
  static (double, double) _paperHue(
    Float32List c,
    Float32List light,
    Float32List spread,
    int n,
  ) {
    const int steps = 100;
    final Float32List votes = Float32List(steps * steps);
    int cell(int i) {
      final double sum = math.max(1, c[i * 3] + c[i * 3 + 1] + c[i * 3 + 2]);
      final int u = (c[i * 3] / sum * steps).toInt().clamp(1, steps - 2);
      final int v = (c[i * 3 + 2] / sum * steps).toInt().clamp(1, steps - 2);
      return v * steps + u;
    }

    for (int i = 0; i < n; i++) {
      final double weight = light[i] * light[i] / (4 + spread[i]);
      final int at = cell(i);
      for (final int o in const <int>[0, 1, -1, steps, -steps]) {
        votes[at + o] += o == 0 ? weight : weight * 0.5;
      }
    }
    int best = 0;
    for (int i = 0; i < votes.length; i++) {
      if (votes[i] > votes[best]) best = i;
    }
    double su = 0, sv = 0, sw = 0;
    for (int i = 0; i < n; i++) {
      final int at = cell(i);
      if ((at % steps - best % steps).abs() > 1 ||
          (at ~/ steps - best ~/ steps).abs() > 1) {
        continue;
      }
      final double sum = math.max(1, c[i * 3] + c[i * 3 + 1] + c[i * 3 + 2]);
      final double weight = light[i];
      su += c[i * 3] / sum * weight;
      sv += c[i * 3 + 2] / sum * weight;
      sw += weight;
    }
    return sw == 0 ? (1 / 3, 1 / 3) : (su / sw, sv / sw);
  }

  /// Marks the cells that show paper. Starting from the bright ones, paper goes
  /// on as long as light changes slowly. A darker part at the rim of the page
  /// with the same colour is paper in a hard shadow.
  static Uint8List _findPaper(
    Float32List c,
    Float32List light,
    Float32List spread, //
    int nx,
    int ny,
    double u,
    double v,
  ) {
    final int n = nx * ny;
    final Uint8List same = Uint8List(n);
    final List<double> bright = <double>[];
    for (int i = 0; i < n; i++) {
      final double sum = math.max(1, c[i * 3] + c[i * 3 + 1] + c[i * 3 + 2]);
      final double off =
          (c[i * 3] / sum - u).abs() + (c[i * 3 + 2] / sum - v).abs();
      if (off < 0.035 && spread[i] < light[i] * 0.3) {
        same[i] = 1;
        bright.add(light[i]);
      }
    }
    final Uint8List paper = Uint8List(n);
    if (bright.isEmpty) return paper;
    bright.sort();
    final double top = bright[(bright.length * 0.9).toInt()];
    final List<int> open = <int>[];
    for (int i = 0; i < n; i++) {
      if (same[i] == 1 && light[i] > top * 0.85) {
        paper[i] = 1;
        open.add(i);
      }
    }
    void grow() {
      while (open.isNotEmpty) {
        final int i = open.removeLast(), x = i % nx, y = i ~/ nx;
        for (final (int dx, int dy) in const <(int, int)>[
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ]) {
          final int px = x + dx, py = y + dy;
          if (px < 0 || py < 0 || px >= nx || py >= ny) continue;
          final int k = py * nx + px;
          if (paper[k] == 1 ||
              same[k] == 0 ||
              light[k] < light[i] * 0.88 ||
              light[k] < top * 0.25) {
            continue;
          }
          paper[k] = 1;
          open.add(k);
        }
      }
    }

    grow();
    // Hard shadows.
    final Uint8List seen = Uint8List(n);
    for (int s = 0; s < n; s++) {
      if (seen[s] == 1 ||
          paper[s] == 1 ||
          same[s] == 0 ||
          light[s] < top * 0.38) {
        continue;
      }
      final List<int> part = <int>[s];
      seen[s] = 1;
      bool rim = false;
      for (int k = 0; k < part.length; k++) {
        final int x = part[k] % nx, y = part[k] ~/ nx;
        rim = rim || x == 0 || y == 0 || x == nx - 1 || y == ny - 1;
        for (final (int dx, int dy) in const <(int, int)>[
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ]) {
          final int px = x + dx, py = y + dy;
          if (px < 0 || py < 0 || px >= nx || py >= ny) continue;
          final int q = py * nx + px;
          if (seen[q] == 1 || paper[q] == 1 || same[q] == 0) continue;
          if ((light[q] / light[part[k]] - 1).abs() > 0.12) continue;
          seen[q] = 1;
          part.add(q);
        }
      }
      if (rim && part.length > n * 0.04) {
        for (final int k in part) {
          paper[k] = 1;
        }
      }
    }
    return paper;
  }

  /// Carries the paper on under pictures, then evens out single cells.
  static Float32List _fill(Float32List c, Uint8List known, int nx, int ny) {
    final int n = nx * ny;
    final Float32List out = Float32List(n * 3);
    final Float32List weight = Float32List(n);
    for (int i = 0; i < n; i++) {
      if (known[i] == 0) continue;
      weight[i] = 1;
      for (int k = 0; k < 3; k++) {
        out[i * 3 + k] = c[i * 3 + k];
      }
    }
    // Nearest known paper from the left and right, above and below, by distance.
    final Float32List sum = Float32List(n * 3), total = Float32List(n);
    void sweep(int start, int step, int length) {
      double far = double.infinity;
      int last = -1;
      for (int k = 0, i = start; k < length; k++, i += step) {
        if (weight[i] == 1) {
          last = i;
          far = 0;
        } else if (last >= 0) {
          far++;
          final double w = 1 / far;
          total[i] += w;
          for (int q = 0; q < 3; q++) {
            sum[i * 3 + q] += out[last * 3 + q] * w;
          }
        }
      }
    }

    for (int round = 0; round < 2; round++) {
      for (int y = 0; y < ny; y++) {
        sweep(y * nx, 1, nx);
        sweep(y * nx + nx - 1, -1, nx);
      }
      for (int x = 0; x < nx; x++) {
        sweep(x, nx, ny);
        sweep((ny - 1) * nx + x, -nx, ny);
      }
      for (int i = 0; i < n; i++) {
        if (weight[i] == 1 || total[i] == 0) continue;
        for (int q = 0; q < 3; q++) {
          out[i * 3 + q] = sum[i * 3 + q] / total[i];
        }
        weight[i] = 1;
      }
    }
    for (int i = 0; i < n; i++) {
      // No paper anywhere: leave the light alone.
      if (weight[i] == 0) out.fillRange(i * 3, i * 3 + 3, white);
    }
    final Float32List one = Float32List(n);
    for (int k = 0; k < 3; k++) {
      for (int i = 0; i < n; i++) {
        one[i] = out[i * 3 + k];
      }
      _soften(one, nx, ny, 1);
      for (int i = 0; i < n; i++) {
        out[i * 3 + k] = one[i];
      }
    }
    return out;
  }

  static void _soften(Float32List v, int nx, int ny, int times) {
    final Float32List t = Float32List(v.length);
    for (int round = 0; round < times; round++) {
      for (int y = 0; y < ny; y++) {
        for (int x = 0; x < nx; x++) {
          final int i = y * nx + x;
          t[i] =
              (v[x > 0 ? i - 1 : i] + 2 * v[i] + v[x < nx - 1 ? i + 1 : i]) / 4;
        }
      }
      for (int y = 0; y < ny; y++) {
        for (int x = 0; x < nx; x++) {
          final int i = y * nx + x;
          v[i] =
              (t[y > 0 ? i - nx : i] + 2 * t[i] + t[y < ny - 1 ? i + nx : i]) /
              4;
        }
      }
    }
  }

  /// Slightly yellow or blue paper is white paper in warm or cool light.
  /// Clearly coloured paper keeps its colour.
  static (double, double, double) _tint(
    Float32List paper,
    Uint8List known,
    int n,
    (double, double) from,
  ) {
    double r = 0, g = 0, b = 0;
    for (int i = 0; i < n; i++) {
      if (known[i] == 0) continue;
      r += paper[i * 3];
      g += paper[i * 3 + 1];
      b += paper[i * 3 + 2];
    }
    final double top = math.max(r, math.max(g, b));
    if (top <= 0) return (1, 1, 1);
    final double colour = 1 - math.min(r, math.min(g, b)) / top;
    final double keep = smooth(from.$1, from.$2, colour);
    return (
      1 + (r / top - 1) * keep,
      1 + (g / top - 1) * keep,
      1 + (b / top - 1) * keep,
    );
  }

  static (double, double) _levels(
    Uint8List rgb,
    int width,
    int height,
    Float32List paper,
    Uint8List known, //
    Float32List spread,
    int nx,
    int ny,
  ) {
    final Int32List counts = Int32List(256);
    int ink = 0;
    final List<double> calm = <double>[];
    for (int cy = 0; cy < ny; cy++) {
      for (int cx = 0; cx < nx; cx++) {
        final int at = cy * nx + cx;
        if (known[at] == 0) continue;
        final double p = math.max(
          1,
          0.299 * paper[at * 3] +
              0.587 * paper[at * 3 + 1] +
              0.114 * paper[at * 3 + 2],
        );
        calm.add(spread[at] / p);
        final int y1 = (cy + 1) * height ~/ ny, x1 = (cx + 1) * width ~/ nx;
        for (int y = cy * height ~/ ny; y < y1; y++) {
          for (int x = cx * width ~/ nx; x < x1; x++) {
            final int q = (y * width + x) * 3;
            final double v = _light(rgb[q], rgb[q + 1], rgb[q + 2]) / p;
            if (v > 0.75) continue;
            counts[(v * white).toInt().clamp(0, 255)]++;
            ink++;
          }
        }
      }
    }
    double level = 0;
    if (ink > width * height * 0.0005) {
      int left = (ink * 0.1).ceil(), v = 0;
      while (v < 255 && (left -= counts[v]) > 0) {
        v++;
      }
      level = v.toDouble();
    }
    calm.sort();
    return (level, calm.isEmpty ? 0 : calm[calm.length ~/ 3]);
  }
}

/// 0 below [from], 1 above [to], smooth in between.
double smooth(double from, double to, double x) {
  final double t = ((x - from) / (to - from)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}
