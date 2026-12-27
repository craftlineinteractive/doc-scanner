import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry.dart';
import 'quad_features.dart';
import 'quad_weights.dart';

/// An outline with its share of the probability. The shares of all outlines
/// of a photo and of "no page here" add up to 1.
typedef ScoredQuad = ({List<PagePoint> quad, double chance});

/// Outlines that go on to the comparison with each other.
const int _kept = 14;

/// Judges all outlines of one photo: the winner first, then the others by
/// their chance.
///
/// Each outline first gets a score from its own measures. The best ones are
/// then compared: an outline inside a likely larger one is probably a table or
/// a picture on the page. [measures] belongs to [quads].
List<ScoredQuad> scoreQuads(
  List<List<PagePoint>> quads,
  List<List<double>> measures,
) {
  final Float64List own = Float64List(quads.length);
  for (int i = 0; i < quads.length; i++) {
    own[i] = ownScore(measures[i]);
  }
  final List<int> order = List<int>.generate(quads.length, (int i) => i)
    ..sort((int a, int b) {
      final int byScore = own[b].compareTo(own[a]);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
  final List<int> top = order.take(_kept).toList();
  if (top.isEmpty) return const <ScoredQuad>[];
  final int n = top.length;
  final List<List<PagePoint>> q = <List<PagePoint>>[for (final int i in top) quads[i]];
  final List<double> area = q.map(areaOf).toList();
  final List<double> p = <double>[for (final int i in top) 1 / (1 + math.exp(-own[i]))];
  final List<List<double>> within = <List<double>>[
    for (int i = 0; i < n; i++)
      <double>[for (int k = 0; k < n; k++) i == k ? 1 : _shareIn(q[i], q[k])],
  ];
  final Float64List score = Float64List(n);
  for (int i = 0; i < n; i++) {
    double holder = 0, held = 0, apart = 0, apartLarge = 0, clash = 0;
    // One side a little further in: a printed frame, or a dark heading taken
    // for the desk.
    double larger = 0, smaller = 0, largerLead = -1, smallerLead = -1;
    for (int k = 0; k < n; k++) {
      if (k == i) continue;
      final double ik = within[i][k], ki = within[k][i];
      final double size = area[k] / math.max(1, area[i]);
      final double lead =
          (own[top[k]] - own[top[i]]).clamp(-4.0, 4.0) / 4;
      if (ik > 0.9 && size > 1.02 && size <= 1.12) {
        larger = math.max(larger, p[k]);
        largerLead = math.max(largerLead, lead);
      }
      if (ki > 0.9 && size < 0.98 && size >= 0.89) {
        smaller = math.max(smaller, p[k]);
        smallerLead = math.max(smallerLead, lead);
      }
      if (ik > 0.9 && size > 1.12) {
        holder = math.max(holder, p[k]);
      } else if (ki > 0.9 && size < 0.89) {
        held = math.max(held, p[k]);
      } else if (ik < 0.15 && ki < 0.15) {
        apart = math.max(apart, p[k]);
        if (size > 1.35) apartLarge = math.max(apartLarge, p[k]);
      } else if (!(ik > 0.9 && ki > 0.9)) {
        clash = math.max(clash, p[k]);
      }
    }
    final List<double> f = <double>[
      own[top[i]].clamp(-8.0, 8.0) / 4,
      holder, held, apart, apartLarge, clash, //
      own[top[i]] >= own[top[0]] - 1e-9 ? 1 : 0,
      larger, smaller, largerLead, smallerLead, //
    ];
    double s = kCompareBias;
    for (int j = 0; j < f.length; j++) {
      s += f[j] * kCompareWeights[j];
    }
    score[i] = s;
  }
  // "No page" has score 0.
  final double most = math.max(0, score.reduce(math.max));
  double total = math.exp(-most);
  final List<double> e = <double>[for (final double s in score) math.exp(s - most)];
  for (final double v in e) {
    total += v;
  }
  final List<int> best = List<int>.generate(n, (int i) => i)
    ..sort((int a, int b) {
      final int byScore = e[b].compareTo(e[a]);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
  // Nearly the same outline found twice is one outline.
  final List<ScoredQuad> out = <ScoredQuad>[];
  final Set<int> done = <int>{};
  for (final int i in best) {
    if (done.contains(i)) continue;
    double chance = 0;
    for (final int k in best) {
      if (done.contains(k) || !sameOutline(q[k], q[i], kSameOutline)) continue;
      done.add(k);
      chance += e[k] / total;
    }
    out.add((quad: q[i], chance: chance));
  }
  // The winner is the best single outline. Joining may have changed the order
  // of the ones behind it.
  final List<ScoredQuad> behind = out.sublist(1);
  final List<int> byChance = List<int>.generate(behind.length, (int i) => i)
    ..sort((int a, int b) {
      final int c = behind[b].chance.compareTo(behind[a].chance);
      return c != 0 ? c : a.compareTo(b);
    });
  return <ScoredQuad>[out.first, for (final int i in byChance) behind[i]];
}

/// Corners closer than this, in pixels of the small copy, are the same.
const double kSameOutline = 8.87;

/// Score of one outline from its own measures.
double ownScore(List<double> f) {
  double s = kOwnBias;
  int w = 0;
  void add(double value) {
    s += (value - kOwnMean[w]) * kOwnWeights[w];
    w++;
  }

  f.forEach(add);
  for (final double v in f) {
    add(v * v);
  }
  for (int i = 0; i < kPairs.length; i += 2) {
    add(f[kPairs[i]] * f[kPairs[i + 1]]);
  }
  // Bends: the effect of a measure may change from a certain value on.
  for (int k = 0; k < kBends.length; k++) {
    add(math.max(0, f[kBent[k % kBent.length]] - kBends[k]));
  }
  assert(w == kOwnWeights.length && f.length == kQuadFeatureCount);
  return s;
}

/// Share of [a] that lies in [b], on a grid of 5 by 5 points.
double _shareIn(List<PagePoint> a, List<PagePoint> b) {
  int n = 0;
  for (int i = 0; i < 5; i++) {
    final double u = (i + 0.5) / 5;
    for (int k = 0; k < 5; k++) {
      final double v = (k + 0.5) / 5;
      final double x =
          (a[0].x * (1 - u) + a[1].x * u) * (1 - v) +
          (a[3].x * (1 - u) + a[2].x * u) * v;
      final double y =
          (a[0].y * (1 - u) + a[1].y * u) * (1 - v) +
          (a[3].y * (1 - u) + a[2].y * u) * v;
      bool inside = true;
      for (int s = 0; s < 4 && inside; s++) {
        final PagePoint p = b[s], q = b[(s + 1) % 4];
        inside = (q.x - p.x) * (y - p.y) - (q.y - p.y) * (x - p.x) >= 0;
      }
      if (inside) n++;
    }
  }
  return n / 25;
}

/// True when every corner of [a] has a corner of [b] within [near] pixels.
bool sameOutline(List<PagePoint> a, List<PagePoint> b, double near) => a.every(
  (PagePoint p) => b.any(
    (PagePoint q) => (p.x - q.x).abs() < near && (p.y - q.y).abs() < near,
  ),
);
