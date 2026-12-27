import 'dart:math' as math;
import 'dart:typed_data';

/// Ink cut out of a photo of white paper.
class SignatureInk {
  const SignatureInk({
    required this.rgba,
    required this.width,
    required this.height,
  });

  /// Four bytes per pixel, see-through where there was paper.
  final Uint8List rgba;
  final int width;
  final int height;

  static const int _cell = 24;

  /// Finds the ink in [rgba] pixels. `null` when there is no writing.
  ///
  /// The light on the paper is worked out in small squares, so a shadow does
  /// not become ink.
  static SignatureInk? cut(Uint8List rgba, int width, int height) {
    final int nx = math.max(1, (width / _cell).ceil());
    final int ny = math.max(1, (height / _cell).ceil());
    int light(int p) => (rgba[p] + 2 * rgba[p + 1] + rgba[p + 2]) >> 2;

    // Bright part of every square, then of its surroundings, because thick
    // ink can fill a square.
    final Float32List own = Float32List(nx * ny);
    final Int32List counts = Int32List(256);
    for (int cy = 0; cy < ny; cy++) {
      for (int cx = 0; cx < nx; cx++) {
        counts.fillRange(0, 256, 0);
        final int y1 = math.min(height, (cy + 1) * _cell);
        final int x1 = math.min(width, (cx + 1) * _cell);
        int all = 0;
        for (int y = cy * _cell; y < y1; y += 2) {
          for (int x = cx * _cell; x < x1; x += 2) {
            counts[light((y * width + x) * 4)]++;
            all++;
          }
        }
        int v = 255;
        for (int left = (all * 0.2).round(); v > 0; v--) {
          left -= counts[v];
          if (left < 0) break;
        }
        own[cy * nx + cx] = v.toDouble();
      }
    }
    final Float32List paper = Float32List(nx * ny);
    for (int cy = 0; cy < ny; cy++) {
      for (int cx = 0; cx < nx; cx++) {
        double best = 1;
        for (int y = math.max(0, cy - 2); y <= math.min(ny - 1, cy + 2); y++) {
          for (int x = math.max(0, cx - 2); x <= math.min(nx - 1, cx + 2); x++) {
            best = math.max(best, own[y * nx + x]);
          }
        }
        paper[cy * nx + cx] = best;
      }
    }

    final Uint8List out = Uint8List(width * height * 4);
    int x0 = width, y0 = height, x1 = -1, y1 = -1, strong = 0;
    for (int y = 0; y < height; y++) {
      final double gy = ((y + 0.5) / _cell - 0.5).clamp(0, ny - 1);
      final int ya = gy.floor(), yb = math.min(ny - 1, ya + 1);
      final double fy = gy - ya;
      for (int x = 0; x < width; x++) {
        final double gx = ((x + 0.5) / _cell - 0.5).clamp(0, nx - 1);
        final int xa = gx.floor(), xb = math.min(nx - 1, xa + 1);
        final double fx = gx - xa;
        final double white =
            (paper[ya * nx + xa] * (1 - fx) + paper[ya * nx + xb] * fx) *
                (1 - fy) +
            (paper[yb * nx + xa] * (1 - fx) + paper[yb * nx + xb] * fx) * fy;
        final int p = (y * width + x) * 4;
        final double dark = 1 - light(p) / white;
        // Paper grain below, full ink above.
        final double a = ((dark - 0.16) / 0.26).clamp(0, 1);
        if (a <= 0) continue;
        for (int c = 0; c < 3; c++) {
          out[p + c] = (rgba[p + c] * 235 / white).round().clamp(0, 255);
        }
        out[p + 3] = (a * 255).round();
        if (a > 0.6) {
          strong++;
          if (x < x0) x0 = x;
          if (x > x1) x1 = x;
          if (y < y0) y0 = y;
          if (y > y1) y1 = y;
        }
      }
    }
    // A few dots are dust; half the picture is not a signature either.
    if (strong < 120 || strong > width * height * 0.45) return null;
    final int rim = math.max(4, math.max(width, height) ~/ 100);
    x0 = math.max(0, x0 - rim);
    y0 = math.max(0, y0 - rim);
    x1 = math.min(width - 1, x1 + rim);
    y1 = math.min(height - 1, y1 + rim);
    final int w = x1 - x0 + 1, h = y1 - y0 + 1;
    final Uint8List cut = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      final int from = ((y0 + y) * width + x0) * 4;
      cut.setRange(y * w * 4, (y + 1) * w * 4, out, from);
    }
    return SignatureInk(rgba: cut, width: w, height: h);
  }
}
