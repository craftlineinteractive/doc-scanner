import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:docscanner/dev/scan_lab/generator/benchmark_list.dart';
import 'package:docscanner/dev/scan_lab/generator/flat_page_painter.dart';
import 'package:docscanner/dev/scan_lab/generator/quad_score.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_photographer.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simple text hash (FNV-1a, 32 bits).
int _hash(Iterable<int> data) {
  int h = 0x811C9DC5;
  for (final int v in data) {
    h = ((h ^ v) * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// A page with four coloured quarters, so positions can be checked by colour.
Uint8List _quarters(PageKind kind) {
  final Uint8List p = Uint8List(kind.width * kind.height * 4);
  for (int y = 0; y < kind.height; y++) {
    for (int x = 0; x < kind.width; x++) {
      final int q = (y * 2 ~/ kind.height) * 2 + (x * 2 ~/ kind.width);
      final int at = (y * kind.width + x) * 4;
      p[at] = q == 0 || q == 3 ? 250 : 5;
      p[at + 1] = q == 1 || q == 3 ? 250 : 5;
      p[at + 2] = q == 2 ? 250 : 5;
      p[at + 3] = 255;
    }
  }
  return p;
}

void main() {
  test('the benchmark list is fixed; change the version with it', () {
    final String all = <SceneSpec>[
      ...kTuningScenes, ...kHeldOutScenes, //
    ].map((SceneSpec s) => s.describe()).join('\n');
    expect((kBenchmarkVersion, _hash(all.codeUnits)), (1, 2898331699));
    for (final List<SceneSpec> set in <List<SceneSpec>>[kTuningScenes, kHeldOutScenes]) {
      expect(
        set.map((SceneSpec s) => (s.page, s.background)).toSet(),
        hasLength(PageKind.values.length * SceneBackground.values.length),
      );
    }
    expect(
      kTuningScenes.map((SceneSpec s) => s.seed).toSet().intersection(
        kHeldOutScenes.map((SceneSpec s) => s.seed).toSet(),
      ),
      isEmpty,
    );
  });

  test('the same scene gives the same pixels', () {
    const SceneSpec s = SceneSpec(
      id: 'd', seed: 99, page: PageKind.idCard, background: SceneBackground.wood,
      width: 300, height: 400, roll: 8, tiltX: 12, shadow: 0.4, noise: 4, blur: 1, //
    );
    final Uint8List page = _quarters(PageKind.idCard);
    final int first = _hash(photograph(s, page).rgb);
    expect(_hash(photograph(s, page).rgb), first);
  });

  test('true corners match the drawn page', () {
    for (int i = 0; i < 12; i++) {
      final SceneSpec base = kTuningScenes[i * 5];
      final SceneSpec s = SceneSpec(
        id: 'c', seed: base.seed, page: base.page,
        background: SceneBackground.darkDesk, width: 480, height: 640,
        roll: base.roll, tiltX: base.tiltX, tiltY: base.tiltY, fill: base.fill, //
      );
      final ScenePhoto photo = photograph(s, _quarters(s.page));
      final double cx = photo.corners.map((Corner c) => c.x).reduce((double a, double b) => a + b) / 4;
      final double cy = photo.corners.map((Corner c) => c.y).reduce((double a, double b) => a + b) / 4;
      for (int k = 0; k < 4; k++) {
        final Corner c = photo.corners[k];
        final double length = math.sqrt(math.pow(cx - c.x, 2) + math.pow(cy - c.y, 2));
        List<int> at(double pixels) {
          final int x = (c.x + (cx - c.x) / length * pixels).round();
          final int y = (c.y + (cy - c.y) / length * pixels).round();
          final int p = (y * photo.width + x) * 3;
          return photo.rgb.sublist(p, p + 3);
        }

        // Three pixels inside is page, three outside is desk.
        final List<int> want = <List<int>>[
          <int>[250, 5, 5], <int>[5, 250, 5], <int>[250, 250, 5], <int>[5, 5, 250], //
        ][k];
        final List<int> inside = at(4), outside = at(-4);
        for (int ch = 0; ch < 3; ch++) {
          expect(inside[ch], closeTo(want[ch], 60), reason: 'scene $i corner $k');
          expect(outside[ch], lessThan(90), reason: 'scene $i corner $k');
        }
      }
    }
  });

  test('a cut-off corner lies outside the picture, light map follows shadow', () {
    const SceneSpec s = SceneSpec(
      id: 'k', seed: 5, page: PageKind.letter, background: SceneBackground.cloth,
      width: 240, height: 320, corner: CornerProblem.cutOff, shadow: 0.5, //
    );
    final ScenePhoto p = photograph(s, _quarters(PageKind.letter));
    expect(p.corners[2].x, greaterThan(240));
    expect(p.light.reduce(math.min), closeTo(128, 3));
    expect(p.light.reduce(math.max), 255);
  });

  test('scores: same, moved and separate shapes', () {
    List<Corner> box(double x, double y, double size) => <Corner>[
      (x: x, y: y), (x: x + size, y: y),
      (x: x + size, y: y + size), (x: x, y: y + size), //
    ];
    expect(QuadScore.of(box(0, 0, 100), box(0, 0, 100), longSide: 200).overlap, closeTo(1, 1e-9));
    final QuadScore half = QuadScore.of(box(0, 0, 100), box(50, 0, 100), longSide: 200);
    expect(half.overlap, closeTo(1 / 3, 1e-9));
    expect(half.worstCorner, closeTo(0.25, 1e-9));
    expect(QuadScore.of(box(0, 0, 100), box(300, 0, 100), longSide: 200).overlap, 0);
  });

  testWidgets('every page kind can be drawn', (WidgetTester tester) async {
    await tester.runAsync(() async {
      const String out = String.fromEnvironment('SCENE_SHEET');
      for (final PageKind kind in PageKind.values) {
        final Uint8List flat = await paintFlatPage(kind, 7);
        expect(flat, hasLength(kind.width * kind.height * 4));
        // Paper stays mostly light and there is something on it.
        int dark = 0;
        for (int i = 0; i < flat.length; i += 4) {
          if (flat[i] < 140) dark++;
        }
        final double share = dark / (flat.length / 4);
        expect(share, inExclusiveRange(0, 0.6), reason: kind.name);
        if (out.isEmpty) continue;
        for (int k = 0; k < 2; k++) {
          final SceneSpec s = kTuningScenes[kind.index + k * 14 + kind.index * 7];
          final ScenePhoto photo = photograph(s, await paintFlatPage(s.page, s.seed));
          final Uint8List rgba = Uint8List(photo.width * photo.height * 4);
          for (int i = 0; i < photo.width * photo.height; i++) {
            for (int c = 0; c < 3; c++) {
              rgba[i * 4 + c] = photo.rgb[i * 3 + c];
            }
            rgba[i * 4 + 3] = 255;
          }
          final ui.ImmutableBuffer b = await ui.ImmutableBuffer.fromUint8List(rgba);
          final ui.Codec codec = await ui.ImageDescriptor.raw(
            b, width: photo.width, height: photo.height,
            pixelFormat: ui.PixelFormat.rgba8888, //
          ).instantiateCodec(targetWidth: 360);
          final ui.Image image = (await codec.getNextFrame()).image;
          final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${kind.index}_$k.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    });
  });
}
