import 'dart:math' as math;
import 'dart:typed_data';

import '../edges/geometry.dart';

/// Nine numbers that carry points of one plane onto another.
class PlaneMap {
  const PlaneMap(this.m);

  /// The map that takes each point of [from] to the same point of [to].
  /// `null` when three of the points lie on one line.
  static PlaneMap? between(List<PagePoint> from, List<PagePoint> to) {
    final List<List<double>> a = <List<double>>[];
    for (int i = 0; i < 4; i++) {
      final PagePoint p = from[i], q = to[i];
      a.add(<double>[p.x, p.y, 1, 0, 0, 0, -q.x * p.x, -q.x * p.y, q.x]);
      a.add(<double>[0, 0, 0, p.x, p.y, 1, -q.y * p.x, -q.y * p.y, q.y]);
    }
    for (int col = 0; col < 8; col++) {
      int best = col;
      for (int row = col + 1; row < 8; row++) {
        if (a[row][col].abs() > a[best][col].abs()) best = row;
      }
      if (a[best][col].abs() < 1e-10) return null;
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
    return PlaneMap(
      Float64List.fromList(<double>[
        for (int i = 0; i < 8; i++) a[i][8] / a[i][i],
        1,
      ]),
    );
  }

  final Float64List m;

  PagePoint apply(PagePoint p) {
    final double d = m[6] * p.x + m[7] * p.y + m[8];
    return (
      x: (m[0] * p.x + m[1] * p.y + m[2]) / d,
      y: (m[3] * p.x + m[4] * p.y + m[5]) / d,
    );
  }
}

/// Size of the flat page and how strongly it shrinks the photo.
class FlatSize {
  const FlatSize(this.width, this.height, this.shrink);

  /// The largest size that adds no pixels the photo does not have, with the
  /// shape [ratio] and no longer than [longSide].
  ///
  /// [corners] are in pixels of the full photo.
  factory FlatSize.of(List<PagePoint> corners, double ratio, int longSide) {
    final double across = math.max(
      distanceBetween(corners[0], corners[1]),
      distanceBetween(corners[3], corners[2]),
    );
    final double down = math.max(
      distanceBetween(corners[0], corners[3]),
      distanceBetween(corners[1], corners[2]),
    );
    // A leaning page is short in one direction; that one is stretched, so that
    // the sharper direction loses nothing.
    double height = math.max(down, across / ratio);
    double width = height * ratio;
    final double cap = math.min(1, longSide / math.max(width, height));
    width *= cap;
    height *= cap;
    final int w = math.max(1, width.round()), h = math.max(1, height.round());
    return FlatSize(w, h, math.max(1, math.max(across / w, down / h)));
  }

  final int width;
  final int height;

  int get longSide => math.max(width, height);

  /// Photo pixels for each pixel of the flat page along the denser side; 1
  /// when nothing is lost.
  final double shrink;
}

/// The corners from which the page is cut when its content is turned by
/// [degrees] (positive turns it clockwise), as points of the flat page.
List<PagePoint> turnedFrame(int width, int height, double degrees) {
  final double a = -degrees * math.pi / 180;
  final double cs = math.cos(a), sn = math.sin(a);
  final double cx = width / 2, cy = height / 2;
  return <PagePoint>[
    for (final (double x, double y) in <(double, double)>[
      (0, 0), (width.toDouble(), 0),
      (width.toDouble(), height.toDouble()), (0, height.toDouble()), //
    ])
      (
        x: cx + (x - cx) * cs - (y - cy) * sn,
        y: cy + (x - cx) * sn + (y - cy) * cs,
      ),
  ];
}

/// [corners] a hair further in (0.3 percent of the page on each
/// side, two pixels of the photo at least), so that
/// no sliver of the table shows at the border. Sides on the border of the
/// photo stay where they are.
List<PagePoint> trimmedCorners(
  List<PagePoint> corners,
  double width,
  double height,
) {
  const double part = 0.006;
  double x = 0, y = 0;
  for (final PagePoint p in corners) {
    x += p.x / 4;
    y += p.y / 4;
  }
  double inward(double v, double middle, double size) =>
      v < size * 0.005 || v > size * 0.995
      ? v
      : v + (middle - v).sign * math.max((middle - v).abs() * part, 2);
  return <PagePoint>[
    for (final PagePoint p in corners)
      (x: inward(p.x, x, width), y: inward(p.y, y, height)),
  ];
}
