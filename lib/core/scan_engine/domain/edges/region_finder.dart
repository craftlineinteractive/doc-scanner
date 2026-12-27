import 'dart:math' as math;
import 'dart:typed_data';

import 'cue_maps.dart';
import 'geometry.dart';

/// Four-sided outlines of areas that stand out as a whole.
///
/// Two kinds of area are tried: calm ones enclosed by edges, at several edge
/// levels, and light ones, at several brightness levels. The outline survives
/// a covered corner, a fold or a bent side, where lines alone fail.
List<List<PagePoint>> findRegions(
  Uint8List rgb,
  CueMaps m, {
  List<double> edgeLevels = const <double>[2.2, 3.5, 6, 10, 18],
  int lightLevels = 7,
}) {
  final int n = m.width * m.height;
  final List<List<PagePoint>> out = <List<PagePoint>>[];
  final Uint8List mask = Uint8List(n);

  for (final double level in edgeLevels) {
    for (int i = 0; i < n; i++) {
      mask[i] = m.magnitude[i] < level ? 1 : 0;
    }
    _outlines(mask, m.width, m.height, out, grow: 1.2);
  }

  // Paper is light in every channel, so the darkest channel separates best.
  final Uint8List low = Uint8List(n);
  final Int32List histogram = Int32List(256);
  for (int i = 0; i < n; i++) {
    final int v = math.min(
      rgb[i * 3],
      math.min(rgb[i * 3 + 1], rgb[i * 3 + 2]),
    );
    low[i] = v;
    histogram[v]++;
  }
  int at(double share) {
    int sum = 0;
    for (int v = 0; v < 256; v++) {
      sum += histogram[v];
      if (sum >= n * share) return v;
    }
    return 255;
  }

  final int dark = at(0.03), light = at(0.97);
  if (light - dark > 12) {
    for (int step = 1; step <= lightLevels; step++) {
      final int level = dark + (light - dark) * step ~/ (lightLevels + 1);
      for (int i = 0; i < n; i++) {
        mask[i] = low[i] > level ? 1 : 0;
      }
      _outlines(mask, m.width, m.height, out, grow: 0.5);
    }
  }
  return out;
}

void _outlines(
  Uint8List mask,
  int width,
  int height,
  List<List<PagePoint>> out, {
  required double grow,
}) {
  // Row by row: each run of set pixels joins the areas it touches in the row
  // above. Areas are numbered in the order of their first pixel.
  final int smallest = width * height ~/ 250;
  final List<int> parent = <int>[];
  int root(int i) {
    int r = i;
    while (parent[r] != r) {
      r = parent[r];
    }
    while (parent[i] != r) {
      final int next = parent[i];
      parent[i] = r;
      i = next;
    }
    return r;
  }

  final List<int> starts = <int>[], ends = <int>[], ids = <int>[], rows = <int>[];
  int above = 0, aboveEnd = 0;
  for (int y = 0; y < height; y++) {
    final int row = y * width, first = starts.length;
    int x = 0, k = above;
    while (x < width) {
      if (mask[row + x] == 0) {
        x++;
        continue;
      }
      final int from = x;
      while (x < width && mask[row + x] != 0) {
        x++;
      }
      final int to = x - 1;
      int id = -1;
      while (k < aboveEnd && ends[k] < from) {
        k++;
      }
      for (int n = k; n < aboveEnd && starts[n] <= to; n++) {
        final int other = root(ids[n]);
        if (id < 0) {
          id = other;
        } else if (other < id) {
          parent[id] = other;
          id = other;
        } else {
          parent[other] = id;
        }
      }
      if (id < 0) {
        id = parent.length;
        parent.add(id);
      }
      starts.add(from);
      ends.add(to);
      ids.add(id);
      rows.add(y);
    }
    above = first;
    aboveEnd = starts.length;
  }
  final Int32List count = Int32List(parent.length);
  for (int n = 0; n < ids.length; n++) {
    ids[n] = root(ids[n]);
    count[ids[n]] += ends[n] - starts[n] + 1;
  }
  final Map<int, List<PagePoint>> outlines = <int, List<PagePoint>>{
    for (int id = 0; id < count.length; id++)
      if (count[id] >= smallest) id: <PagePoint>[],
  };
  if (outlines.isEmpty) return;
  // The first and last pixel of an area in each row are enough.
  final Int32List lastRow = Int32List(parent.length)..fillRange(0, parent.length, -1);
  for (int n = 0; n < ids.length; n++) {
    final List<PagePoint>? edge = outlines[ids[n]];
    if (edge == null) continue;
    final PagePoint right = (x: ends[n] + grow, y: rows[n].toDouble());
    if (lastRow[ids[n]] == rows[n]) {
      edge.last = right;
    } else {
      lastRow[ids[n]] = rows[n];
      edge
        ..add((x: starts[n] - grow, y: rows[n].toDouble()))
        ..add(right);
    }
  }
  for (final List<PagePoint> edge in outlines.values) {
    final List<PagePoint> hull = convexHull(edge);
    final List<PagePoint>? quad = hullToQuad(hull);
    if (quad == null) continue;
    final double area = areaOf(quad);
    // A shape that is not four-sided gains a lot of area on the way.
    if (area < smallest || areaOf(hull) < area * 0.8) continue;
    if (area > width * height * 1.3) continue;
    out.add(quad);
  }
}
