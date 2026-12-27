import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docscanner/core/scan_engine/domain/crop/border_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';

const int _w = 700, _h = 1000;

Uint8List _page([int paper = 225]) {
  final math.Random r = math.Random(3);
  final Uint8List p = Uint8List(_w * _h * 3);
  for (int i = 0; i < p.length; i++) {
    p[i] = paper + r.nextInt(9) - 4;
  }
  return p;
}

void _box(Uint8List p, int x0, int y0, int x1, int y1, int v) {
  for (int y = y0; y < y1; y++) {
    p.fillRange((y * _w + x0) * 3, (y * _w + x1) * 3, v);
  }
}

int _dark(Uint8List p) {
  int n = 0;
  for (int i = 0; i < p.length; i += 3) {
    if (p[i] < 150) n++;
  }
  return n;
}

void main() {
  test('strips of table at every side and in corners are covered', () {
    final Uint8List p = _page();
    _box(p, 0, 0, _w, 3, 60);
    _box(p, 0, _h - 4, 300, _h, 60);
    _box(p, 0, 200, 2, 600, 60);
    // A wedge that ends in the corner, as on the emulator's test page.
    for (int y = 0; y < 90; y++) {
      final int thick = 5 - y ~/ 18;
      _box(p, _w - thick, y, _w, y + 1, 40);
    }
    expect(cleanBorder(p, _w, _h), greaterThan(0));
    expect(_dark(p), 0);
  });

  test('a last pixel that is only half table is covered too', () {
    final Uint8List p = _page();
    _box(p, _w - 1, 0, _w, 40, 185);
    cleanBorder(p, _w, _h);
    for (int y = 0; y < 40; y++) {
      expect(p[((y + 1) * _w - 1) * 3], greaterThan(215));
    }
  });

  test('print is never changed', () {
    final Uint8List p = _page();
    // A table line that runs off the page, a letter at the rim, a heading
    // bar, a line of text just inside, and a line along the side.
    _box(p, 0, 300, 400, 303, 30);
    _box(p, 0, 400, 4, 418, 30);
    _box(p, 0, 500, _w, 560, 30);
    _box(p, 100, 12, 500, 20, 30);
    _box(p, 10, 600, 12, 900, 30);
    final Uint8List before = Uint8List.fromList(p);
    cleanBorder(p, _w, _h);
    expect(p, before);
  });

  test('dark paper, grey shade and tiny pictures are left alone', () {
    final Uint8List night = _page(50);
    _box(night, 0, 0, _w, 3, 10);
    final Uint8List shade = _page();
    _box(shade, 0, 0, _w, 4, 190);
    for (final Uint8List p in <Uint8List>[night, shade]) {
      expect(cleanBorder(p, _w, _h), 0);
    }
    expect(cleanBorder(Uint8List(8 * 8 * 3), 8, 8), 0);
  });
}
