import 'dart:math' as math;
import 'dart:typed_data';

/// Edge information for every pixel of the small copy.
///
/// The gradient comes from the colour channel that changes most, so a yellow
/// page on a wooden desk of the same brightness still has an edge.
class CueMaps {
  CueMaps._(this.width, this.height)
    : gx = Float32List(width * height),
      gy = Float32List(width * height),
      magnitude = Float32List(width * height),
      strength = Float32List(width * height);

  /// [rgb] holds three bytes a pixel.
  factory CueMaps.of(Uint8List rgb, int width, int height) {
    final CueMaps m = CueMaps._(width, height);
    // A picture this small has no edges worth finding; the maps stay empty.
    if (width >= 8 && height >= 8) {
      m._gradient(_smooth(rgb, width, height));
      m._normalise();
    }
    return m;
  }

  final int width;
  final int height;

  /// Change per pixel in grey levels, towards the lighter side.
  final Float32List gx;
  final Float32List gy;
  final Float32List magnitude;

  /// [magnitude] compared with the calmer of its two sides, 0 to 1. Faint lines
  /// on a plain desk count, single threads of a cloth do not.
  final Float32List strength;

  /// Half the size of the area that counts as surroundings, and how far its
  /// middle lies to either side of the edge.
  static const int _around = 9;
  static const int _beside = 12;

  /// Blur of 1 2 1 in both directions.
  static Uint8List _smooth(Uint8List p, int w, int h) {
    final int stride = w * 3;
    final Uint8List out = Uint8List(p.length);
    // Three rows, already blurred sideways.
    Int32List up = Int32List(stride), at = Int32List(stride);
    Int32List down = Int32List(stride);
    void sideways(int y, Int32List to) {
      final int row = y * stride, last = stride - 3;
      for (int i = 3; i < last; i++) {
        final int c = row + i;
        to[i] = (p[c - 3] + 2 * p[c] + p[c + 3] + 2) >> 2;
      }
      for (int i = 0; i < 3; i++) {
        to[i] = (3 * p[row + i] + p[row + i + 3] + 2) >> 2;
        final int c = row + last + i;
        to[last + i] = (p[c - 3] + 3 * p[c] + 2) >> 2;
      }
    }

    sideways(0, at);
    up.setAll(0, at);
    for (int y = 0; y < h; y++) {
      if (y < h - 1) {
        sideways(y + 1, down);
      } else {
        down.setAll(0, at);
      }
      final int row = y * stride;
      for (int i = 0; i < stride; i++) {
        out[row + i] = (up[i] + 2 * at[i] + down[i] + 2) >> 2;
      }
      final Int32List spare = up;
      up = at;
      at = down;
      down = spare;
    }
    return out;
  }

  void _gradient(Uint8List p) {
    final int stride = width * 3;
    for (int y = 1; y < height - 1; y++) {
      for (int x = 1; x < width - 1; x++) {
        final int at = y * stride + x * 3;
        int bestX = 0, bestY = 0, best = -1;
        for (int k = 0; k < 3; k++) {
          final int c = at + k, u = c - stride, d = c + stride;
          final int dx =
              3 * (p[u + 3] - p[u - 3] + p[d + 3] - p[d - 3]) +
              10 * (p[c + 3] - p[c - 3]);
          final int dy =
              3 * (p[d - 3] - p[u - 3] + p[d + 3] - p[u + 3]) +
              10 * (p[d] - p[u]);
          final int size = dx * dx + dy * dy;
          if (size > best) {
            best = size;
            bestX = dx;
            bestY = dy;
          }
        }
        final int i = y * width + x;
        gx[i] = bestX / 32;
        gy[i] = bestY / 32;
        magnitude[i] = math.sqrt(best) / 32;
      }
    }
  }

  void _normalise() {
    // Sum of everything above and left of each pixel.
    final int w1 = width + 1;
    final Float64List sums = Float64List(w1 * (height + 1));
    for (int y = 0; y < height; y++) {
      double row = 0;
      for (int x = 0; x < width; x++) {
        row += magnitude[y * width + x];
        sums[(y + 1) * w1 + x + 1] = sums[y * w1 + x + 1] + row;
      }
    }
    double mean(int cx, int cy) {
      final int y0 = math.max(0, cy - _around);
      final int y1 = math.min(height, cy + _around + 1);
      final int x0 = math.max(0, cx - _around);
      final int x1 = math.min(width, cx + _around + 1);
      if (x1 <= x0 || y1 <= y0) return double.infinity;
      return (sums[y1 * w1 + x1] -
              sums[y0 * w1 + x1] -
              sums[y1 * w1 + x0] +
              sums[y0 * w1 + x0]) /
          ((x1 - x0) * (y1 - y0));
    }

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int i = y * width + x;
        final double m = magnitude[i];
        // Too faint for any use; saves most of the work.
        if (m < 0.8) continue;
        // The page may be printed to the rim, but then the desk beside it is
        // calm, so the calmer of the two sides decides.
        final int ox = (gx[i] / m * _beside).round();
        final int oy = (gy[i] / m * _beside).round();
        final double around = math.min(mean(x + ox, y + oy), mean(x - ox, y - oy));
        strength[i] = m / (m + 1.6 * around + 2);
      }
    }
  }

  /// Pixels on the ridge of an edge.
  Int32List ridges() {
    final List<int> out = <int>[];
    for (int y = 2; y < height - 2; y++) {
      for (int x = 2; x < width - 2; x++) {
        final int i = y * width + x;
        final double m = magnitude[i];
        if (m < 1.2 || strength[i] < 0.22) continue;
        final double ax = gx[i].abs(), ay = gy[i].abs();
        final int step;
        if (ax > 2.4 * ay) {
          step = 1;
        } else if (ay > 2.4 * ax) {
          step = width;
        } else {
          step = gx[i] * gy[i] > 0 ? width + 1 : width - 1;
        }
        if (m >= magnitude[i - step] && m > magnitude[i + step]) out.add(i);
      }
    }
    return Int32List.fromList(out);
  }
}
