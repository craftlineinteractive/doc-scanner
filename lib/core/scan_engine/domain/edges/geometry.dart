import 'dart:math' as math;

/// A point in pixels, or in fractions where the text says so.
typedef PagePoint = ({double x, double y});

/// Straight line `nx * x + ny * y = d` with a normal of length 1.
class PageLine {
  const PageLine(this.nx, this.ny, this.d);

  /// The line through two points; its normal points to the left of a to b
  /// on a screen with y going down.
  factory PageLine.through(PagePoint a, PagePoint b) {
    final double dx = b.x - a.x, dy = b.y - a.y;
    final double length = math.sqrt(dx * dx + dy * dy);
    if (length == 0) return const PageLine(1, 0, 0);
    final double nx = dy / length, ny = -dx / length;
    return PageLine(nx, ny, nx * a.x + ny * a.y);
  }

  final double nx;
  final double ny;
  final double d;

  double distance(double x, double y) => nx * x + ny * y - d;

  /// Where two lines meet, or `null` when they are nearly parallel.
  PagePoint? meet(PageLine o) {
    final double det = nx * o.ny - ny * o.nx;
    if (det.abs() < 1e-6) return null;
    return (x: (d * o.ny - o.d * ny) / det, y: (nx * o.d - o.nx * d) / det);
  }
}

double signedArea(List<PagePoint> p) {
  double sum = 0;
  for (int i = 0; i < p.length; i++) {
    final PagePoint a = p[i], b = p[(i + 1) % p.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum / 2;
}

double distanceBetween(PagePoint a, PagePoint b) {
  final double dx = a.x - b.x, dy = a.y - b.y;
  return math.sqrt(dx * dx + dy * dy);
}

/// Puts four corners in the order top left, top right, bottom right, bottom
/// left as seen in the photo, going clockwise on screen.
///
/// Top left is the start of the side that is the upper one of the two sides
/// lying flattest, so a page turned by up to 45 degrees starts at the corner a
/// person would call top left.
List<PagePoint> orderCorners(List<PagePoint> corners) {
  assert(corners.length == 4);
  double cx = 0, cy = 0;
  for (final PagePoint p in corners) {
    cx += p.x / 4;
    cy += p.y / 4;
  }
  final List<PagePoint> round = <PagePoint>[...corners]
    ..sort((PagePoint a, PagePoint b) {
      final int byAngle = math
          .atan2(a.y - cy, a.x - cx)
          .compareTo(math.atan2(b.y - cy, b.x - cx));
      return byAngle != 0 ? byAngle : (a.x + a.y).compareTo(b.x + b.y);
    });
  int best = 0;
  double bestValue = -double.infinity;
  for (int i = 0; i < 4; i++) {
    // Clockwise, the top side runs to the right.
    final PagePoint a = round[i], b = round[(i + 1) % 4];
    final PagePoint c = round[(i + 2) % 4], d = round[(i + 3) % 4];
    double right(PagePoint p, PagePoint q) =>
        (q.x - p.x) / math.max(1e-9, distanceBetween(p, q));
    final double value = right(a, b) + right(d, c);
    if (value > bestValue + 1e-9) {
      bestValue = value;
      best = i;
    }
  }
  return <PagePoint>[for (int i = 0; i < 4; i++) round[(best + i) % 4]];
}

/// True when the corners go round once without a dent or a flat corner.
bool isConvex(List<PagePoint> p) {
  double? sign;
  for (int i = 0; i < p.length; i++) {
    final PagePoint a = p[i], b = p[(i + 1) % p.length];
    final PagePoint c = p[(i + 2) % p.length];
    final double cross =
        (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
    if (cross.abs() < 1e-9) return false;
    sign ??= cross.sign;
    if (cross.sign != sign) return false;
  }
  return p.length > 2;
}

/// Inner angle at corner [i] in degrees.
double cornerAngle(List<PagePoint> p, int i) {
  final PagePoint o = p[i];
  final PagePoint a = p[(i + 3) % 4], b = p[(i + 1) % 4];
  final double ax = a.x - o.x, ay = a.y - o.y, bx = b.x - o.x, by = b.y - o.y;
  final double cos =
      (ax * bx + ay * by) /
      math.max(1e-9, math.sqrt((ax * ax + ay * ay) * (bx * bx + by * by)));
  return math.acos(cos.clamp(-1.0, 1.0)) * 180 / math.pi;
}

/// The part of [subject] inside the convex shape [edge].
List<PagePoint> clipTo(List<PagePoint> subject, List<PagePoint> edge) {
  final double turn = signedArea(edge) < 0 ? -1 : 1;
  List<PagePoint> out = subject;
  for (int i = 0; i < edge.length && out.isNotEmpty; i++) {
    final PagePoint a = edge[i], b = edge[(i + 1) % edge.length];
    double side(PagePoint p) =>
        turn * ((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x));
    final List<PagePoint> next = <PagePoint>[];
    for (int k = 0; k < out.length; k++) {
      final PagePoint p = out[k], q = out[(k + 1) % out.length];
      final double sp = side(p), sq = side(q);
      if (sp >= 0) next.add(p);
      if ((sp > 0 && sq < 0) || (sp < 0 && sq > 0)) {
        final double t = sp / (sp - sq);
        next.add((x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t));
      }
    }
    out = next;
  }
  return out;
}

double areaOf(List<PagePoint> p) => p.length < 3 ? 0 : signedArea(p).abs();

/// Shared area divided by total area, 0 to 1.
double overlapOf(List<PagePoint> a, List<PagePoint> b) {
  final double shared = areaOf(clipTo(a, b));
  final double union = areaOf(a) + areaOf(b) - shared;
  return union <= 0 ? 0 : shared / union;
}

/// The smallest convex shape around [points], clockwise on screen.
List<PagePoint> convexHull(List<PagePoint> points) {
  final List<PagePoint> p = <PagePoint>[...points]
    ..sort((PagePoint a, PagePoint b) {
      final int byX = a.x.compareTo(b.x);
      return byX != 0 ? byX : a.y.compareTo(b.y);
    });
  if (p.length < 3) return p;
  List<PagePoint> half(Iterable<PagePoint> from) {
    final List<PagePoint> h = <PagePoint>[];
    for (final PagePoint c in from) {
      while (h.length > 1) {
        final PagePoint a = h[h.length - 2], b = h.last;
        if ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) > 0) break;
        h.removeLast();
      }
      h.add(c);
    }
    return h..removeLast();
  }

  return <PagePoint>[...half(p), ...half(p.reversed)];
}

/// Turns a convex shape into four corners by dropping, again and again, the
/// side whose neighbours can be extended over it with the least extra area.
/// A folded, cut or rounded corner comes back as the corner it should be.
List<PagePoint>? hullToQuad(List<PagePoint> hull) {
  final List<PagePoint> p = <PagePoint>[...hull];
  while (p.length > 4) {
    int best = -1;
    double bestArea = double.infinity;
    PagePoint? bestPoint;
    final int n = p.length;
    for (int i = 0; i < n; i++) {
      final PagePoint before = p[(i + n - 1) % n], a = p[i];
      final PagePoint b = p[(i + 1) % n], after = p[(i + 2) % n];
      final double rx = a.x - before.x, ry = a.y - before.y;
      final double sx = b.x - after.x, sy = b.y - after.y;
      final double det = rx * sy - ry * sx;
      if (det.abs() < 1e-9) continue;
      final double t = ((b.x - a.x) * sy - (b.y - a.y) * sx) / det;
      // The neighbours must meet on the outer side.
      if (t < 0) continue;
      final PagePoint q = (x: a.x + rx * t, y: a.y + ry * t);
      final double extra = areaOf(<PagePoint>[a, q, b]);
      if (extra < bestArea) {
        bestArea = extra;
        best = i;
        bestPoint = q;
      }
    }
    if (best < 0) return null;
    final int next = (best + 1) % p.length;
    p[best] = bestPoint!;
    p.removeAt(next);
  }
  return p.length == 4 && isConvex(p) ? p : null;
}
