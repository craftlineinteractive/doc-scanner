import 'dart:math' as math;
import 'dart:typed_data';

/// Covers thin strips of the table that are left at the rim of a flat page
/// with the paper right beside them. Works on three bytes per pixel.
///
/// Only strips are touched that are clearly darker than the paper, thinner
/// than about 0.8 percent of the page, and long or in a corner. Print that
/// runs further into the page, and single letters at the rim, stay.
/// Returns how many lines of pixels were covered.
int cleanBorder(Uint8List px, int width, int height) {
  final int depth = math.max(3, (math.max(width, height) * 0.006).round());
  if (math.min(width, height) < depth * 6) return 0;
  final int row = width * 3;
  final int last = (height - 1) * row;
  return _side(px, 0, 3, row, width, depth) +
      _side(px, last, 3, -row, width, depth) +
      _side(px, 0, row, 3, height, depth) +
      _side(px, (width - 1) * 3, row, -3, height, depth);
}

/// One side: [along] steps to the next place on the rim, [inward] into the
/// page.
int _side(
  Uint8List px,
  int start,
  int along,
  int inward,
  int length,
  int depth,
) {
  // Thickness of the dark strip at every place, and where its paper is.
  final Int32List dark = Int32List(length);
  final Int32List paper = Int32List(length);
  for (int i = 0; i < length; i++) {
    final int rim = start + i * along;
    int best = -1, light = -1;
    for (int d = depth + 2; d <= depth * 2 + 2; d++) {
      final int at = rim + d * inward;
      final int v = _light(px, at);
      if (v > light) {
        light = v;
        best = at;
      }
    }
    paper[i] = best;
    // On dark paper a strip cannot be told from print.
    if (light < 90) continue;
    int d = 0;
    while (d <= depth && _light(px, rim + d * inward) * 100 < light * 78) {
      d++;
    }
    // Half a pixel of table only makes the last pixel grey.
    if (d == 0 &&
        _light(px, rim) * 100 < light * 92 &&
        _light(px, rim + inward) * 100 >= light * 92) {
      d = 1;
    }
    // Deeper than a strip can be: this belongs to the page.
    dark[i] = d > depth ? 0 : d;
  }

  int covered = 0;
  final int longEnough = math.max(12, (length * 0.03).round());
  final int corner = depth * 2;
  for (int i = 0; i < length; i++) {
    if (dark[i] == 0) continue;
    int end = i;
    // Noise may break a strip for a pixel or two.
    for (int j = i + 1; j < length && j - end <= 3; j++) {
      if (dark[j] > 0) end = j;
    }
    final int size = end - i + 1;
    final bool atCorner = (i < corner || end >= length - corner) && size >= 6;
    if (size >= longEnough || atCorner) {
      for (int k = i; k <= end; k++) {
        if (dark[k] == 0) continue;
        final int rim = start + k * along;
        // Two more for the soft edge of the strip.
        for (int d = 0; d < dark[k] + 2; d++) {
          final int at = rim + d * inward;
          px[at] = px[paper[k]];
          px[at + 1] = px[paper[k] + 1];
          px[at + 2] = px[paper[k] + 2];
        }
        covered++;
      }
    }
    i = end;
  }
  return covered;
}

int _light(Uint8List px, int at) => (px[at] + 2 * px[at + 1] + px[at + 2]) >> 2;
