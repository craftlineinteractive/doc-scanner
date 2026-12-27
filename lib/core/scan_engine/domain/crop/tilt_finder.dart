import 'dart:math' as math;
import 'dart:typed_data';

/// How far the print on a flat page is turned.
class PrintTilt {
  const PrintTilt(this.degrees, this.confidence);
  static const PrintTilt none = PrintTilt(0, 0);

  /// Positive when the lines run down to the right.
  final double degrees;

  /// 0 to 1.
  final double confidence;

  /// Smaller tilts cannot be seen, larger ones are not a crooked print but
  /// something else, such as a slanted drawing.
  static const double least = 0.2;
  static const double most = 5;
  static const double sureFrom = 0.6;

  /// Whether the page should be turned back.
  bool get isWorthFixing =>
      confidence >= sureFrom && degrees.abs() >= least && degrees.abs() <= most;
}

/// Finds the tilt from text lines and table rules.
///
/// [grey] is the flat page, one byte a pixel, about 900 pixels on the long
/// side. Rows of print pile up in few rows of pixels only when they are
/// counted along their own direction.
PrintTilt findTilt(Uint8List grey, int width, int height) {
  if (width < 60 || height < 60) return PrintTilt.none;
  final Int32List ink = _ink(grey, width, height);
  if (ink.length < 400) return PrintTilt.none;

  final _Rows all = _Rows(ink, width, height, 0, width);
  const double reach = 6;
  const int steps = 60;
  final Float64List score = Float64List(steps + 1);
  int best = 0;
  for (int i = 0; i <= steps; i++) {
    score[i] = all.score(-reach + i * reach * 2 / steps);
    if (score[i] > score[best]) best = i;
  }
  if (best == 0 || best == steps) return PrintTilt.none;
  double fine(_Rows rows, double from, double span) {
    double at = from, top = -1;
    for (double step = span; step >= 0.02; step /= 2) {
      for (final double d in <double>[at - step, at, at + step]) {
        final double v = rows.score(d);
        if (v > top) {
          top = v;
          at = d;
        }
      }
    }
    return at;
  }

  final double angle = fine(all, -reach + best * reach * 2 / steps, 0.1);
  final double top = all.score(angle);
  // Print has one clear direction; a picture has none.
  final List<double> sorted = <double>[...score]..sort();
  final double usual = math.max(1e-9, sorted[sorted.length ~/ 2]);
  final double clear = ((top / usual - 1.25) / 1.0).clamp(0.0, 1.0);
  // The left and the right half must agree.
  double agree = 0;
  final _Rows left = _Rows(ink, width, height, 0, width ~/ 2);
  final _Rows right = _Rows(ink, width, height, width ~/ 2, width);
  if (left.count > 150 && right.count > 150) {
    double near(_Rows rows) {
      double at = angle, most = -1;
      for (double d = angle - 1.5; d <= angle + 1.5; d += 0.1) {
        final double v = rows.score(d);
        if (v > most) {
          most = v;
          at = d;
        }
      }
      return at;
    }

    final double off = math.max(
      (near(left) - angle).abs(),
      (near(right) - angle).abs(),
    );
    agree = (1.3 - off).clamp(0.0, 1.0);
  }
  return PrintTilt(angle, clear * agree);
}

/// Pixels clearly darker than their surroundings, away from the rim, where
/// the desk may show.
Int32List _ink(Uint8List p, int w, int h) {
  final Int32List sums = Int32List((w + 1) * (h + 1));
  for (int y = 0; y < h; y++) {
    int row = 0;
    for (int x = 0; x < w; x++) {
      row += p[y * w + x];
      sums[(y + 1) * (w + 1) + x + 1] = sums[y * (w + 1) + x + 1] + row;
    }
  }
  const int around = 10;
  final int rimX = math.max(4, w * 3 ~/ 100), rimY = math.max(4, h * 3 ~/ 100);
  final List<int> out = <int>[];
  for (int y = rimY; y < h - rimY; y++) {
    final int y0 = math.max(0, y - around), y1 = math.min(h, y + around + 1);
    for (int x = rimX; x < w - rimX; x++) {
      final int x0 = math.max(0, x - around), x1 = math.min(w, x + around + 1);
      final int sum =
          sums[y1 * (w + 1) + x1] -
          sums[y0 * (w + 1) + x1] -
          sums[y1 * (w + 1) + x0] +
          sums[y0 * (w + 1) + x0];
      if (p[y * w + x] * (x1 - x0) * (y1 - y0) < sum * 0.88) out.add(y * w + x);
    }
  }
  return Int32List.fromList(out);
}

class _Rows {
  _Rows(Int32List ink, int width, this.height, int from, int to)
    : _x = Float32List(ink.length),
      _y = Float32List(ink.length),
      _middle = (from + to) / 2,
      _bins = Float32List(height + (to - from) ~/ 4 + 8) {
    for (final int i in ink) {
      final int x = i % width;
      if (x < from || x >= to) continue;
      _x[count] = x - _middle;
      _y[count] = (i ~/ width).toDouble();
      count++;
    }
  }

  final int height;
  final Float32List _x;
  final Float32List _y;
  final double _middle;
  final Float32List _bins;
  int count = 0;

  /// High when the pixels fall into few rows along [degrees].
  double score(double degrees) {
    _bins.fillRange(0, _bins.length, 0);
    final double slope = math.tan(degrees * math.pi / 180);
    final double shift = (_bins.length - height) / 2;
    for (int i = 0; i < count; i++) {
      final double at = _y[i] - _x[i] * slope + shift;
      if (at < 0 || at >= _bins.length - 1) continue;
      final int bin = at.toInt();
      final double part = at - bin;
      _bins[bin] += 1 - part;
      _bins[bin + 1] += part;
    }
    // Steps between rows, not the counts: a dark picture is no text line.
    double sum = 0;
    for (int i = 1; i < _bins.length; i++) {
      final double d = _bins[i] - _bins[i - 1];
      sum += d * d;
    }
    return sum;
  }
}
