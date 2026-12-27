import 'dart:math' as math;
import 'dart:typed_data';

import 'cue_maps.dart';
import 'geometry.dart';

/// A long straight edge, with its strength sampled along the way so that any
/// part of it can be judged at once.
class FoundLine {
  FoundLine._(this.line, this.isBorder, int samples)
    : _light = Float32List(samples + 1),
      _dark = Float32List(samples + 1),
      _hit = Float32List(samples + 1);

  /// Reads the edge along [line]. A border of the photo has no edge.
  factory FoundLine.read(CueMaps m, PageLine line, {bool isBorder = false}) {
    final double reach = math.sqrt(
      (m.width * m.width + m.height * m.height).toDouble(),
    );
    final int samples = (reach * 2 / _step).ceil();
    final FoundLine f = FoundLine._(line, isBorder, samples);
    f._reach = reach;
    if (isBorder) return f;
    final double cx = line.nx * line.d, cy = line.ny * line.d;
    for (int i = 0; i < samples; i++) {
      final double t = i * _step - reach;
      final double x = cx - line.ny * t, y = cy + line.nx * t;
      double light = 0, dark = 0;
      if (x > 1 && y > 1 && x < m.width - 2 && y < m.height - 2) {
        for (int o = -1; o <= 1; o++) {
          final int px = (x + line.nx * o).round();
          final int py = (y + line.ny * o).round();
          final int at = py * m.width + px;
          final double size = m.magnitude[at];
          if (size < 0.8) continue;
          final double along =
              (m.gx[at] * line.nx + m.gy[at] * line.ny) / size;
          final double value = m.strength[at] * along * along * along.sign;
          if (value > light) light = value;
          if (-value > dark) dark = -value;
        }
      }
      f._light[i + 1] = f._light[i] + light;
      f._dark[i + 1] = f._dark[i] + dark;
      f._hit[i + 1] = f._hit[i] + (math.max(light, dark) > 0.2 ? 1 : 0);
    }
    return f;
  }

  static const double _step = 2;

  final PageLine line;
  final bool isBorder;
  double _reach = 0;
  final Float32List _light;
  final Float32List _dark;
  final Float32List _hit;

  /// Position of a point along the line, for the methods below.
  double along(PagePoint p) => -line.ny * p.x + line.nx * p.y;

  double _mean(Float32List sums, double from, double to) {
    final int n = sums.length - 1;
    final int a = ((math.min(from, to) + _reach) / _step).round().clamp(0, n);
    final int b = ((math.max(from, to) + _reach) / _step).round().clamp(0, n);
    return b <= a ? 0 : (sums[b] - sums[a]) / (b - a);
  }

  /// Mean strength of the edge between two positions, for the direction
  /// (lighter on the normal's side, or darker) that is stronger there.
  double support(double from, double to) => math.max(
    _mean(_light, from, to),
    _mean(_dark, from, to),
  );

  /// Share of the way with any edge.
  double cover(double from, double to) => _mean(_hit, from, to);
}

/// Finds long straight edges: every edge pixel votes for the lines that pass
/// through it in its own direction.
List<FoundLine> findLines(CueMaps m, {int limit = 34}) {
  const int turns = 180;
  final Float64List cs = Float64List(turns), sn = Float64List(turns);
  for (int t = 0; t < turns; t++) {
    cs[t] = math.cos(t * math.pi / turns);
    sn[t] = math.sin(t * math.pi / turns);
  }
  final double cx = m.width / 2, cy = m.height / 2;
  final int reach = math.sqrt(cx * cx + cy * cy).ceil() + 2;
  final int span = reach * 2 + 1;
  final Float32List votes = Float32List(turns * span);
  final Int32List ridges = m.ridges();
  for (final int i in ridges) {
    final double x = i % m.width - cx, y = i ~/ m.width - cy;
    final double angle = _direction(m, i) * turns / math.pi;
    final int centre = angle.round();
    final double weight = m.strength[i];
    for (int o = -2; o <= 2; o++) {
      final int t = (centre + o + turns) % turns;
      final int d = (x * cs[t] + y * sn[t]).round() + reach;
      votes[t * span + d] += weight * (o == 0 ? 1 : (o.abs() == 1 ? 0.8 : 0.4));
    }
  }
  // Peaks, strongest first.
  final List<int> peaks = <int>[];
  for (int t = 0; t < turns; t++) {
    for (int d = 2; d < span - 2; d++) {
      final int at = t * span + d;
      final double v = votes[at];
      if (v < 9) continue;
      bool top = true;
      for (int dt = -2; dt <= 2 && top; dt++) {
        int t2 = t + dt;
        final bool wrapped = t2 < 0 || t2 >= turns;
        t2 = (t2 + turns) % turns;
        final int d0 = wrapped ? span - 1 - d : d;
        for (int dd = -2; dd <= 2; dd++) {
          final int d2 = d0 + dd;
          if (d2 < 0 || d2 >= span || (dt == 0 && dd == 0)) continue;
          final double o = votes[t2 * span + d2];
          if (o > v || (o == v && t2 * span + d2 < at)) {
            top = false;
            break;
          }
        }
      }
      if (top) peaks.add(at);
    }
  }
  peaks.sort((int a, int b) {
    final int byVotes = votes[b].compareTo(votes[a]);
    return byVotes != 0 ? byVotes : a.compareTo(b);
  });

  final List<FoundLine> out = <FoundLine>[];
  // A strong edge has many peaks around its own. They are passed over before
  // the slow part, or a table edge would use up all tries.
  final List<PageLine> tried = <PageLine>[];
  for (final int at in peaks) {
    if (out.length >= limit || tried.length >= limit * 3) break;
    final int t = at ~/ span;
    final PageLine rough = PageLine(
      cs[t],
      sn[t],
      (at % span - reach) + cs[t] * cx + sn[t] * cy,
    );
    if (tried.any((PageLine l) => _close(l, rough, m))) continue;
    tried.add(rough);
    final PageLine line = _fit(m, ridges, rough);
    final bool known = out.any((FoundLine f) => _same(f.line, line, m));
    if (!known) out.add(FoundLine.read(m, line));
  }
  final double w = m.width.toDouble(), h = m.height.toDouble();
  for (final PageLine border in <PageLine>[
    const PageLine(1, 0, 0), PageLine(1, 0, w), //
    const PageLine(0, 1, 0), PageLine(0, 1, h),
  ]) {
    out.add(FoundLine.read(m, border, isBorder: true));
  }
  return out;
}

/// Direction of the edge at pixel [at], 0 to pi, averaged over its
/// surroundings. Phone cameras store colour in coarse blocks, so an edge seen
/// mostly in colour is a staircase whose single steps point anywhere.
double _direction(CueMaps m, int at) {
  const int reach = 3;
  final int x = at % m.width, y = at ~/ m.width;
  final int x0 = math.max(1, x - reach), x1 = math.min(m.width - 2, x + reach);
  final int y0 = math.max(1, y - reach), y1 = math.min(m.height - 2, y + reach);
  // Twice the angle, so that both sides of a thin line agree.
  double c = 0, s = 0;
  for (int j = y0; j <= y1; j++) {
    final int row = j * m.width;
    for (int i = row + x0; i <= row + x1; i++) {
      final double gx = m.gx[i], gy = m.gy[i];
      c += gx * gx - gy * gy;
      s += 2 * gx * gy;
    }
  }
  final double angle = math.atan2(s, c) / 2;
  return angle < 0 ? angle + math.pi : angle;
}

/// Least squares through the edge pixels close to [line].
PageLine _fit(CueMaps m, Int32List ridges, PageLine line) {
  double sw = 0, sx = 0, sy = 0, sxx = 0, sxy = 0, syy = 0;
  for (final int i in ridges) {
    final double x = (i % m.width).toDouble(), y = (i ~/ m.width).toDouble();
    if (line.distance(x, y).abs() > 2) continue;
    final double along =
        (m.gx[i] * line.nx + m.gy[i] * line.ny).abs() / m.magnitude[i];
    if (along < 0.9) continue;
    final double w = m.strength[i];
    sw += w;
    sx += w * x;
    sy += w * y;
    sxx += w * x * x;
    sxy += w * x * y;
    syy += w * y * y;
  }
  if (sw < 5) return line;
  final double mx = sx / sw, my = sy / sw;
  final double a = sxx / sw - mx * mx, b = sxy / sw - mx * my;
  final double c = syy / sw - my * my;
  // Direction of least spread is the normal.
  final double turn = 0.5 * math.atan2(2 * b, a - c) + math.pi / 2;
  double nx = math.cos(turn), ny = math.sin(turn);
  if (nx * line.nx + ny * line.ny < 0) {
    nx = -nx;
    ny = -ny;
  }
  if (nx * line.nx + ny * line.ny < 0.995) return line;
  return PageLine(nx, ny, nx * mx + ny * my);
}

/// Whether two untouched peaks most likely belong to the same edge.
bool _close(PageLine a, PageLine b, CueMaps m) {
  final double dot = a.nx * b.nx + a.ny * b.ny;
  if (dot.abs() < 0.9975) return false;
  final double cx = m.width / 2, cy = m.height / 2;
  return (a.distance(cx, cy) - b.distance(cx, cy) * dot.sign).abs() < 5;
}

bool _same(PageLine a, PageLine b, CueMaps m) {
  final double dot = a.nx * b.nx + a.ny * b.ny;
  if (dot.abs() < 0.9994) return false;
  final double cx = m.width / 2, cy = m.height / 2;
  return (a.distance(cx, cy) - b.distance(cx, cy) * dot.sign).abs() < 2.5;
}
