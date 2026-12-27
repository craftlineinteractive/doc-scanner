import 'dart:math' as math;

import 'cue_maps.dart';
import 'geometry.dart';
import 'line_finder.dart';
import 'quad_scorer.dart';

/// Joins lines into outlines and keeps the most promising ones.
List<List<PagePoint>> quadsFromLines(
  List<FoundLine> lines,
  CueMaps m, {
  int limit = 48,
}) {
  final double w = m.width.toDouble(), h = m.height.toDouble();
  final double slackX = w * 0.2, slackY = h * 0.2;
  final int n = lines.length;
  // Meeting points of all lines, and where they lie on each line.
  final List<PagePoint?> meets = List<PagePoint?>.filled(n * n, null);
  for (int i = 0; i < n; i++) {
    for (int k = i + 1; k < n; k++) {
      final PageLine a = lines[i].line, b = lines[k].line;
      if ((a.nx * b.nx + a.ny * b.ny).abs() > 0.8) continue;
      final PagePoint? p = a.meet(b);
      if (p == null ||
          p.x < -slackX || p.y < -slackY ||
          p.x > w + slackX || p.y > h + slackY) {
        continue;
      }
      meets[i * n + k] = meets[k * n + i] = p;
    }
  }
  final double smallest = w * h * 0.012;
  final double shortest = math.min(w, h) * 0.07;
  final List<(double, List<PagePoint>)> best = <(double, List<PagePoint>)>[];
  double bar = -double.infinity;

  double sideValue(FoundLine f, PagePoint p, PagePoint q) {
    if (f.isBorder) return 0.3;
    final double a = f.along(p), b = f.along(q);
    final double lo = math.min(a, b), hi = math.max(a, b);
    final double pad = (hi - lo) * 0.03;
    final double on = f.support(lo + pad, hi - pad);
    final double past = (f.cover(lo - 22, lo - 4) + f.cover(hi + 4, hi + 22)) / 2;
    return on * 0.6 + f.cover(lo + pad, hi - pad) * 0.4 - past * 0.18;
  }

  for (int i = 0; i < n; i++) {
    for (int j = i + 1; j < n; j++) {
      // i and j are opposite sides; both must cross k and l.
      final PageLine a = lines[i].line, b = lines[j].line;
      if ((a.nx * b.nx + a.ny * b.ny).abs() < 0.5) continue;
      final List<int> across = <int>[
        for (int k = 0; k < n; k++)
          if (meets[i * n + k] != null && meets[j * n + k] != null) k,
      ];
      for (int x = 0; x < across.length; x++) {
        final int k = across[x];
        // Every outline comes up twice; keep the turn with the lowest line first.
        if (k < i) continue;
        final PagePoint ik = meets[i * n + k]!, jk = meets[j * n + k]!;
        final double sideK = distanceBetween(ik, jk);
        if (sideK < shortest) continue;
        final double vk = sideValue(lines[k], ik, jk);
        for (int z = x + 1; z < across.length; z++) {
          final int l = across[z];
          final PagePoint il = meets[i * n + l]!, jl = meets[j * n + l]!;
          if (distanceBetween(ik, il) < shortest ||
              distanceBetween(jk, jl) < shortest ||
              distanceBetween(il, jl) < shortest) {
            continue;
          }
          final List<PagePoint> quad = <PagePoint>[ik, il, jl, jk];
          final double area = areaOf(quad);
          if (area < smallest || !isConvex(quad)) continue;
          final double vl = sideValue(lines[l], il, jl);
          final double vi = sideValue(lines[i], ik, il);
          final double vj = sideValue(lines[j], jk, jl);
          final double weakest = math.min(math.min(vi, vj), math.min(vk, vl));
          final double value =
              (vi + vj + vk + vl) / 4 +
              weakest * 0.7 +
              0.12 * math.sqrt(math.min(1, area / (w * h)));
          if (value <= bar) continue;
          best.add((value, quad));
          if (best.length >= limit * 8) bar = _trim(best, limit * 3, w * h);
        }
      }
    }
  }
  _trim(best, limit, w * h);
  return <List<PagePoint>>[for (final (_, List<PagePoint> q) in best) q];
}

/// Keeps the best [keep] outlines that differ from each other.
double _trim(List<(double, List<PagePoint>)> all, int keep, double area) {
  final List<int> order = List<int>.generate(all.length, (int i) => i)
    ..sort((int a, int b) {
      final int byValue = all[b].$1.compareTo(all[a].$1);
      return byValue != 0 ? byValue : a.compareTo(b);
    });
  final List<(double, List<PagePoint>)> kept = <(double, List<PagePoint>)>[];
  final double near = math.sqrt(area) * 0.012;
  for (final int i in order) {
    if (kept.length >= keep) break;
    if (!kept.any(((double, List<PagePoint>) k) => sameOutline(k.$2, all[i].$2, near))) {
      kept.add(all[i]);
    }
  }
  all
    ..clear()
    ..addAll(kept);
  return kept.length < keep ? -double.infinity : kept.last.$1;
}
