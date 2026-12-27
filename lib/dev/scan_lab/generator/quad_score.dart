import 'dart:math' as math;

typedef Corner = ({double x, double y});

/// How well found corners match the true ones. Both lists go round the page
/// in the same order, starting top left, in pixels.
class QuadScore {
  const QuadScore({required this.overlap, required this.worstCorner});

  factory QuadScore.of(
    List<Corner> truth,
    List<Corner> found, {
    required double longSide,
  }) {
    double worst = 0;
    for (int i = 0; i < 4; i++) {
      final double dx = truth[i].x - found[i].x, dy = truth[i].y - found[i].y;
      worst = math.max(worst, math.sqrt(dx * dx + dy * dy));
    }
    final double shared = _area(_clip(found, truth));
    final double union = _area(truth) + _area(found) - shared;
    return QuadScore(
      overlap: union <= 0 ? 0 : shared / union,
      worstCorner: worst / longSide,
    );
  }

  /// Shared area divided by total area (IoU), 0 to 1.
  final double overlap;

  /// Largest corner distance as a share of the picture's long side.
  final double worstCorner;

  static double _signed(List<Corner> p) {
    double sum = 0;
    for (int i = 0; i < p.length; i++) {
      final Corner a = p[i], b = p[(i + 1) % p.length];
      sum += a.x * b.y - b.x * a.y;
    }
    return sum / 2;
  }

  static double _area(List<Corner> p) => p.length < 3 ? 0 : _signed(p).abs();

  /// Cuts [subject] to the inside of the convex shape [edge].
  static List<Corner> _clip(List<Corner> subject, List<Corner> edge) {
    final double turn = _signed(edge) < 0 ? -1 : 1;
    List<Corner> out = subject;
    for (int i = 0; i < edge.length && out.isNotEmpty; i++) {
      final Corner a = edge[i], b = edge[(i + 1) % edge.length];
      double side(Corner p) =>
          turn * ((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x));
      final List<Corner> next = <Corner>[];
      for (int k = 0; k < out.length; k++) {
        final Corner p = out[k], q = out[(k + 1) % out.length];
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
}
