import 'dart:math' as math;
import 'annotation.dart';
import 'normalized_point.dart';

/// Simplifies a polyline using Ramer-Douglas-Peucker while preserving endpoints.
List<NormalizedPoint> simplifyPoints(
  List<NormalizedPoint> points, {
  double epsilon = 0.002,
}) {
  if (points.length <= 2) return List<NormalizedPoint>.from(points);

  double maxDist = 0.0;
  int splitIndex = 0;
  final NormalizedPoint first = points.first;
  final NormalizedPoint last = points.last;

  for (int i = 1; i < points.length - 1; i++) {
    final double d = distanceToSegment(points[i], first, last);
    if (d > maxDist) {
      maxDist = d;
      splitIndex = i;
    }
  }

  if (maxDist > epsilon) {
    final List<NormalizedPoint> left = simplifyPoints(
      points.sublist(0, splitIndex + 1),
      epsilon: epsilon,
    );
    final List<NormalizedPoint> right = simplifyPoints(
      points.sublist(splitIndex),
      epsilon: epsilon,
    );
    return <NormalizedPoint>[...left.take(left.length - 1), ...right];
  }
  return <NormalizedPoint>[first, last];
}

/// Shortest Euclidean distance from [p] to segment `[a, b]` in normalized space.
double distanceToSegment(
  NormalizedPoint p,
  NormalizedPoint a,
  NormalizedPoint b,
) {
  final double dx = b.x - a.x;
  final double dy = b.y - a.y;
  final double lenSq = dx * dx + dy * dy;
  if (lenSq == 0.0) {
    return _hypot(p.x - a.x, p.y - a.y);
  }
  final double t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / lenSq).clamp(
    0.0,
    1.0,
  );
  final double projX = a.x + t * dx;
  final double projY = a.y + t * dy;
  return _hypot(p.x - projX, p.y - projY);
}

double _hypot(double dx, double dy) => math.sqrt(dx * dx + dy * dy);

/// Returns all annotations intersected by a circular pointer probe at [point]
/// with radius [radiusNorm]. Includes strokes, shape outlines, text, and signatures.
List<Annotation> hitTestAnnotations(
  NormalizedPoint point,
  double radiusNorm,
  List<Annotation> annotations, {
  double pageAspect = 0.707,
}) {
  final List<Annotation> hits = <Annotation>[];
  for (final Annotation item in annotations) {
    if (_hitsAnnotation(point, radiusNorm, item, pageAspect)) {
      hits.add(item);
    }
  }
  return hits;
}

bool _hitsAnnotation(
  NormalizedPoint point,
  double radiusNorm,
  Annotation item,
  double pageAspect,
) {
  return switch (item) {
    StrokeAnnotation() => _hitsStroke(point, radiusNorm, item),
    ShapeAnnotation() => _hitsShapeOutline(point, radiusNorm, item),
    TextAnnotation() =>
      item.bounds(pageAspect).contains(point, margin: radiusNorm),
    SignatureAnnotation() =>
      item.bounds(pageAspect).contains(point, margin: radiusNorm),
  };
}

bool _hitsStroke(
  NormalizedPoint p,
  double radiusNorm,
  StrokeAnnotation stroke,
) {
  if (stroke.points.isEmpty) return false;
  final double threshold = radiusNorm + stroke.widthNorm * 0.5;
  if (stroke.points.length == 1) {
    final NormalizedPoint only = stroke.points.first;
    return _hypot(p.x - only.x, p.y - only.y) <= threshold;
  }
  for (int i = 0; i < stroke.points.length - 1; i++) {
    if (distanceToSegment(p, stroke.points[i], stroke.points[i + 1]) <=
        threshold) {
      return true;
    }
  }
  return false;
}

bool _hitsShapeOutline(
  NormalizedPoint p,
  double radiusNorm,
  ShapeAnnotation shape,
) {
  final double threshold = radiusNorm + shape.widthNorm * 0.5;
  if (shape.kind == ShapeKind.line || shape.kind == ShapeKind.arrow) {
    return distanceToSegment(p, shape.from, shape.to) <= threshold;
  }

  final double minX = math.min(shape.from.x, shape.to.x);
  final double maxX = math.max(shape.from.x, shape.to.x);
  final double minY = math.min(shape.from.y, shape.to.y);
  final double maxY = math.max(shape.from.y, shape.to.y);

  if (shape.kind == ShapeKind.rectangle) {
    final NormalizedPoint tl = NormalizedPoint(minX, minY);
    final NormalizedPoint tr = NormalizedPoint(maxX, minY);
    final NormalizedPoint br = NormalizedPoint(maxX, maxY);
    final NormalizedPoint bl = NormalizedPoint(minX, maxY);
    return distanceToSegment(p, tl, tr) <= threshold ||
        distanceToSegment(p, tr, br) <= threshold ||
        distanceToSegment(p, br, bl) <= threshold ||
        distanceToSegment(p, bl, tl) <= threshold;
  }

  // Ellipse outline approximation in normalized coordinates.
  final double rx = math.max(0.005, (maxX - minX) * 0.5);
  final double ry = math.max(0.005, (maxY - minY) * 0.5);
  final double cx = (minX + maxX) * 0.5;
  final double cy = (minY + maxY) * 0.5;
  final double normR = _hypot((p.x - cx) / rx, (p.y - cy) / ry);
  final double approxDist = (normR - 1.0).abs() * math.min(rx, ry);
  return approxDist <= threshold;
}

/// Clamps [rect] so it lies strictly inside the `[0 .. 1] x [0 .. 1]` page.
NormalizedRect clampRectToPage(NormalizedRect rect) {
  final double w = rect.width.clamp(0.0, 1.0);
  final double h = rect.height.clamp(0.0, 1.0);
  final double left = rect.left.clamp(0.0, math.max(0.0, 1.0 - w));
  final double top = rect.top.clamp(0.0, math.max(0.0, 1.0 - h));
  return NormalizedRect(left: left, top: top, width: w, height: h);
}

/// Scales [point] about [pivot] by [scale].
NormalizedPoint scaleAround(
  NormalizedPoint point,
  NormalizedPoint pivot,
  double scale,
) {
  return NormalizedPoint(
    pivot.x + (point.x - pivot.x) * scale,
    pivot.y + (point.y - pivot.y) * scale,
  );
}

/// Returns true when drawn [strokes] contain >= 8 points and >= 0.15 pad width of ink.
bool isSignatureDrawable(List<List<NormalizedPoint>> strokes) {
  int totalPoints = 0;
  double totalLength = 0.0;
  for (final List<NormalizedPoint> stroke in strokes) {
    totalPoints += stroke.length;
    for (int i = 0; i < stroke.length - 1; i++) {
      totalLength += _hypot(
        stroke[i + 1].x - stroke[i].x,
        stroke[i + 1].y - stroke[i].y,
      );
    }
  }
  return totalPoints >= 8 && totalLength >= 0.15;
}
