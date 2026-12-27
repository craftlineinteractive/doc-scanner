import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry.dart';

/// Result of measuring an outline on the larger copy.
class RefinedCorners {
  const RefinedCorners(this.corners, this.sidesMeasured);
  final List<PagePoint> corners;

  /// Sides with enough edge points to be measured, 0 to 4. The others stay
  /// where the small copy put them.
  final int sidesMeasured;
}

/// Moves each side of [quad] onto the edge in a larger copy.
///
/// The edge is found at many points along the side, to a fraction of a pixel.
/// A curve is then fitted that ignores points far off (a finger, a fold), and
/// neighbouring curves meet in the corner. [quad] is in pixels of this copy;
/// [reach] is how far the edge may be from it.
RefinedCorners refineCorners(
  Uint8List rgb,
  int width,
  int height,
  List<PagePoint> quad, {
  required double reach,
}) {
  final double turn = signedArea(quad) > 0 ? 1 : -1;
  final List<_Side> sides = <_Side>[
    for (int i = 0; i < 4; i++)
      _Side.find(
        rgb, width, height, quad[i], quad[(i + 1) % 4], turn, reach, //
      ),
  ];
  final List<PagePoint> out = <PagePoint>[
    for (int i = 0; i < 4; i++) _meet(sides[(i + 3) % 4], sides[i], quad[i], reach),
  ];
  return RefinedCorners(
    isConvex(out) ? out : quad,
    sides.where((_Side s) => s.measured).length,
  );
}

/// Where the end of [before] and the start of [after] cross.
PagePoint _meet(_Side before, _Side after, PagePoint start, double reach) {
  PagePoint p = start;
  // Curves are followed by crossing their tangents a few times.
  for (int i = 0; i < 4; i++) {
    final PagePoint? next = before.tangentNear(p).meet(after.tangentNear(p));
    if (next == null) return start;
    p = next;
  }
  // A crossing far away means one of the sides went wrong.
  final double far = math.max(
    reach * 3,
    math.min(before.length, after.length) * 0.12,
  );
  return distanceBetween(p, start) > far ? start : p;
}

class _Side {
  _Side(this.a, this.ux, this.uy, this.length, this.c0, this.c1, this.c2, this.share);

  final PagePoint a;
  final double ux;
  final double uy;
  final double length;

  /// Distance of the edge from the straight side a to b, to the right of the
  /// way (inwards for a clockwise outline): c0 + c1 t + c2 t², t from -1 to 1.
  final double c0;
  final double c1;
  final double c2;
  /// Share of the measuring points that fit; 0 when the side was not found.
  final double share;
  bool get measured => share > 0;

  /// How close the edge comes to the straight side a to b.
  double _nearest() {
    double least = double.infinity;
    for (double t = -1; t <= 1; t += 0.1) {
      least = math.min(least, (c0 + c1 * t + c2 * t * t).abs());
    }
    return least;
  }

  PageLine tangentNear(PagePoint p) {
    final double along = (p.x - a.x) * ux + (p.y - a.y) * uy;
    final double t = (along / length * 2 - 1).clamp(-1.15, 1.15);
    final double off = c0 + c1 * t + c2 * t * t;
    final double slope = (c1 + 2 * c2 * t) * 2 / length;
    final double s = (t + 1) / 2 * length;
    final PagePoint q = (x: a.x + ux * s - uy * off, y: a.y + uy * s + ux * off);
    return PageLine.through(q, (
      x: q.x + ux - uy * slope,
      y: q.y + uy + ux * slope,
    ));
  }

  /// A straight try first. When too little of the side fits, the paper may be
  /// bent, so a wider try looks for a bow.
  static _Side find(
    Uint8List rgb,
    int width,
    int height,
    PagePoint a,
    PagePoint b,
    double turn,
    double reach,
  ) {
    final _Side straight = _measure(rgb, width, height, a, b, turn, reach);
    if (straight.share > 0.75) return straight;
    final double wide = math.max(reach, distanceBetween(a, b) * 0.09);
    final _Side bowed = _measure(
      rgb, width, height, a, b, turn, wide, bowed: true, //
    );
    // The rough side runs through a bowed edge or along its ends. An edge that
    // stays to one side of it is something else, such as a printed line.
    final bool crosses = bowed._nearest() < reach * 0.5;
    return crosses && bowed.share > straight.share * 1.25 + 0.05
        ? bowed
        : straight;
  }

  static _Side _measure(
    Uint8List rgb,
    int width,
    int height,
    PagePoint a,
    PagePoint b,
    double turn,
    double reach, {
    bool bowed = false,
  }) {
    final double length = math.max(1, distanceBetween(a, b));
    final double ux = (b.x - a.x) / length, uy = (b.y - a.y) / length;
    final int count = (length / 7).round().clamp(24, 160);
    final int span = reach.ceil();
    final int cells = span * 2 + 1;
    // Three channels along each crossing, smoothed along the side.
    final Float64List line = Float64List(cells * 3);
    final List<double> ts = <double>[], ds = <double>[], ws = <double>[];
    // The direction of change (light inside or outside) is voted on first.
    final List<List<(double, double, int)>> peaks = <List<(double, double, int)>>[];
    final List<double> places = <double>[];
    double lightIn = 0, darkIn = 0;
    for (int i = 0; i < count; i++) {
      final double part = 0.015 + 0.97 * i / (count - 1);
      final double x = a.x + (b.x - a.x) * part, y = a.y + (b.y - a.y) * part;
      if (x < 2 || y < 2 || x > width - 3 || y > height - 3) continue;
      line.fillRange(0, line.length, 0);
      for (int s = -2; s <= 2; s++) {
        final double sx = x + ux * s * 1.3, sy = y + uy * s * 1.3;
        for (int o = -span; o <= span; o++) {
          final double px = (sx - uy * o).clamp(0, width - 1.001);
          final double py = (sy + ux * o).clamp(0, height - 1.001);
          final int ix = px.toInt(), iy = py.toInt();
          final double fx = px - ix, fy = py - iy;
          final int at = (iy * width + ix) * 3, below = at + width * 3;
          for (int k = 0; k < 3; k++) {
            line[(o + span) * 3 + k] +=
                (rgb[at + k] * (1 - fx) + rgb[at + 3 + k] * fx) * (1 - fy) +
                (rgb[below + k] * (1 - fx) + rgb[below + 3 + k] * fx) * fy;
          }
        }
      }
      // Change at each place, in the channel that changes most.
      final List<double> change = List<double>.filled(cells, 0);
      for (int o = 2; o < cells - 2; o++) {
        double best = 0;
        for (int k = 0; k < 3; k++) {
          final double d =
              (line[(o + 1) * 3 + k] - line[(o - 1) * 3 + k]) * 2 +
              (line[(o + 2) * 3 + k] - line[(o - 2) * 3 + k]);
          if (d.abs() > best.abs()) best = d;
        }
        change[o] = best * turn / 30;
      }
      final List<(double, double, int)> found = <(double, double, int)>[];
      for (int o = 3; o < cells - 3; o++) {
        final double v = change[o].abs();
        if (v < 0.9 || v < change[o - 1].abs() || v <= change[o + 1].abs()) continue;
        final double l = change[o - 1].abs(), r = change[o + 1].abs();
        final double bend = l - 2 * v + r;
        final double sub = bend < -1e-9 ? 0.5 * (l - r) / bend : 0;
        final double at = o + sub.clamp(-0.5, 0.5) - span;
        // Near the expected place counts more.
        final double far = bowed ? 0 : at / (reach * 0.6);
        final double near = 1 / (1 + far * far);
        found.add((at, v * near, change[o] > 0 ? 1 : -1));
      }
      if (found.isEmpty) continue;
      double up = 0, down = 0;
      for (final (double _, double v, int sign) in found) {
        if (sign > 0) {
          up = math.max(up, v);
        } else {
          down = math.max(down, v);
        }
      }
      lightIn += math.min(up, 12);
      darkIn += math.min(down, 12);
      peaks.add(found);
      places.add(part * 2 - 1);
    }
    final int sign = lightIn >= darkIn ? 1 : -1;
    for (int i = 0; i < peaks.length; i++) {
      double at = 0, best = 0;
      for (final (double o, double v, int s) in peaks[i]) {
        if (s == sign && v > best) {
          best = v;
          at = o;
        }
      }
      if (best <= 0) continue;
      ts.add(places[i]);
      ds.add(at);
      ws.add(math.min(best, 10));
    }
    if (ts.length < 10) return _Side(a, ux, uy, length, 0, 0, 0, 0);

    // Start from the line most points agree on, then fit with less and less
    // tolerance.
    double c0 = 0, c1 = 0, c2 = 0, most = -1;
    for (int i = 0; i < ts.length; i += math.max(1, ts.length ~/ 24)) {
      for (int k = i + 1; k < ts.length; k += math.max(1, ts.length ~/ 24)) {
        if ((ts[k] - ts[i]).abs() < 0.4) continue;
        final double m = (ds[k] - ds[i]) / (ts[k] - ts[i]);
        final double c = ds[i] - m * ts[i];
        double agree = 0;
        for (int j = 0; j < ts.length; j++) {
          final double e = (ds[j] - c - m * ts[j]).abs();
          if (e < 1.6) agree += ws[j] * (1 - e / 1.6);
        }
        if (agree > most) {
          most = agree;
          c0 = c;
          c1 = m;
        }
      }
    }
    if (bowed) {
      // A bow through a point near each end and one in the middle.
      final int hop = math.max(1, ts.length ~/ 30);
      for (int i = 0; i < ts.length && ts[i] < -0.45; i += hop) {
        for (int k = ts.length - 1; k > i && ts[k] > 0.45; k -= hop) {
          for (int j = i + 1; j < k; j += hop) {
            if (ts[j].abs() > 0.3) continue;
            final double m1 = (ds[j] - ds[i]) / (ts[j] - ts[i]);
            final double m2 = (ds[k] - ds[j]) / (ts[k] - ts[j]);
            final double q2 = (m2 - m1) / (ts[k] - ts[i]);
            final double q1 = m1 - q2 * (ts[i] + ts[j]);
            final double q0 = ds[i] - q1 * ts[i] - q2 * ts[i] * ts[i];
            double agree = 0;
            for (int n = 0; n < ts.length; n++) {
              final double t = ts[n];
              final double e = (ds[n] - q0 - q1 * t - q2 * t * t).abs();
              if (e < 3) agree += ws[n] * (1 - e / 3);
            }
            if (agree > most) {
              most = agree;
              c0 = q0;
              c1 = q1;
              c2 = q2;
            }
          }
        }
      }
    }
    if (most < 0) return _Side(a, ux, uy, length, 0, 0, 0, 0);
    int used = 0;
    for (int round = 0; round < 7; round++) {
      final double limit = round < 3 ? (bowed ? 7 : reach * 0.35) : math.max(1.2, 3.6 - round * 0.4);
      final bool curved = bowed || round >= 1;
      final Float64List s = Float64List(5), v = Float64List(3);
      used = 0;
      double low = 1, high = -1;
      for (int j = 0; j < ts.length; j++) {
        final double t = ts[j];
        final double e = ds[j] - c0 - c1 * t - c2 * t * t;
        final double q = e / limit;
        if (q.abs() >= 1) continue;
        used++;
        low = math.min(low, t);
        high = math.max(high, t);
        final double w = ws[j] * (1 - q * q) * (1 - q * q);
        double power = w;
        for (int k = 0; k < 5; k++) {
          s[k] += power;
          if (k < 3) v[k] += power * ds[j];
          power *= t;
        }
      }
      if (used < 8) break;
      // A curve needs points along most of the side, and is held back a little.
      final bool bend = curved && high - low > 1.3 && used > 16;
      if (bend) s[4] += s[0] * 0.004;
      final (double, double, double)? fit = _solve(s, v, bend);
      if (fit == null) break;
      (c0, c1, c2) = fit;
    }
    final bool good = used >= math.max(8, count * 0.2);
    return good
        ? _Side(a, ux, uy, length, c0, c1, c2, used / math.max(1, places.length))
        : _Side(a, ux, uy, length, 0, 0, 0, 0);
  }

  static (double, double, double)? _solve(Float64List s, Float64List v, bool bend) {
    if (!bend) {
      final double det = s[0] * s[2] - s[1] * s[1];
      if (det.abs() < 1e-9) return null;
      return (
        (v[0] * s[2] - v[1] * s[1]) / det,
        (s[0] * v[1] - s[1] * v[0]) / det,
        0,
      );
    }
    double det3(
      double a, double b, double c, double d, double e, double f, //
      double g, double h, double i,
    ) => a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
    final double det = det3(s[0], s[1], s[2], s[1], s[2], s[3], s[2], s[3], s[4]);
    if (det.abs() < 1e-9) return null;
    return (
      det3(v[0], s[1], s[2], v[1], s[2], s[3], v[2], s[3], s[4]) / det,
      det3(s[0], v[0], s[2], s[1], v[1], s[3], s[2], v[2], s[4]) / det,
      det3(s[0], s[1], v[0], s[1], s[2], v[1], s[2], s[3], v[2]) / det,
    );
  }
}
