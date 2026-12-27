import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/features/camera/domain/outline_tracker.dart';
import 'package:docscanner/features/camera/domain/scan_camera.dart';
import 'package:flutter_test/flutter_test.dart';

List<PagePoint> _page([double dx = 0, double dy = 0]) => <PagePoint>[
  (x: 0.2 + dx, y: 0.2 + dy),
  (x: 0.8 + dx, y: 0.2 + dy),
  (x: 0.8 + dx, y: 0.8 + dy),
  (x: 0.2 + dx, y: 0.8 + dy),
];

void main() {
  const Duration second = Duration(seconds: 1);
  Duration ms(int v) => Duration(milliseconds: v);

  group('from frame to preview', () {
    test('same shape stays the same, a front camera is mirrored', () {
      const PagePoint p = (x: 0.2, y: 0.7);
      expect(
        frameToPreview(
          p,
          frameAspect: 0.75,
          previewAspect: 0.75,
          sensorAspect: 4 / 3,
        ),
        p,
      );
      final PagePoint m = frameToPreview(
        p,
        frameAspect: 0.75,
        previewAspect: 0.75,
        sensorAspect: 4 / 3,
        isMirrored: true,
      );
      expect(m.x, closeTo(0.8, 1e-9));
      expect(m.y, 0.7);
    });

    for (final (String name, bool upright) in <(String, bool)>[
      ('phone upright', true),
      ('phone on its side', false),
    ]) {
      test('a 4:3 frame on a 16:9 preview, $name', () {
        double aspect(double long) => upright ? 1 / long : long;
        PagePoint map(PagePoint p) => frameToPreview(
          p,
          frameAspect: aspect(4 / 3),
          previewAspect: aspect(16 / 9),
          sensorAspect: 4 / 3,
        );
        expect(map((x: 0.5, y: 0.5)), (x: 0.5, y: 0.5));
        // The preview is the narrower strip of the sensor: its short side cuts
        // an eighth of the sensor off at both ends.
        final PagePoint edge = map(
          upright ? (x: 0.125, y: 0) : (x: 0, y: 0.125),
        );
        expect(edge.x, closeTo(0, 1e-9));
        expect(edge.y, closeTo(0, 1e-9));
      });
    }

    test('the shown shape follows the turn of the picture', () {
      CameraLayout layout(int turns) => CameraLayout(
        texture: 1,
        width: 1440,
        height: 1080,
        quarterTurns: turns,
      );
      expect(layout(0).aspect, closeTo(4 / 3, 1e-9));
      expect(layout(1).aspect, closeTo(3 / 4, 1e-9));
      expect(layout(2).aspect, closeTo(4 / 3, 1e-9));
      expect(layout(3).aspect, closeTo(3 / 4, 1e-9));
    });
  });

  test('takes a page that lies still once, and again only after a move', () {
    final OutlineTracker t = OutlineTracker();
    int shots = 0;
    int at = 0;
    void frames(int count, List<PagePoint> Function(int i) page) {
      for (int i = 0; i < count; i++) {
        if (t.add(page(i), ms(at += 100), second).isReady) {
          shots++;
          t.markTaken();
        }
      }
    }

    // A steady hand still shakes a little.
    frames(9, (int i) => _page(i.isEven ? 0.003 : -0.003));
    expect(shots, 0, reason: 'less than a second');
    frames(4, (_) => _page());
    expect(shots, 1);
    frames(60, (_) => _page());
    expect(shots, 1, reason: 'the same page is not taken twice');
    expect(t.add(_page(), ms(at += 100), second).isTaken, isTrue);
    frames(30, (_) => _page(0.15));
    expect(shots, 2, reason: 'moved away: another page');
    // Page taken off the table, next one put at the same place.
    for (int i = 0; i < 9; i++) {
      t.add(null, ms(at += 100), second);
    }
    frames(15, (_) => _page(0.15));
    expect(shots, 3);
  });

  test('never takes a photo while moving or when it is switched off', () {
    final OutlineTracker t = OutlineTracker();
    for (int i = 0; i < 50; i++) {
      expect(t.add(_page(i * 0.004), ms(i * 100), second).isReady, isFalse);
    }
    t.reset();
    for (int i = 0; i < 50; i++) {
      expect(t.add(_page(), ms(6000 + i * 100), null).isReady, isFalse);
    }
  });

  test('is calm while still, and gone soon after the page', () {
    final OutlineTracker t = OutlineTracker()
      ..add(_page(), Duration.zero, null);
    final double x = t.add(_page(0.01), ms(100), null).corners!.first.x;
    expect(
      x,
      inInclusiveRange(0.2001, 0.2069),
      reason: 'only part of a jitter',
    );
    expect(t.add(null, ms(200), null).corners, isNotNull, reason: 'one miss');
    expect(t.add(null, ms(500), null).corners, isNull);
  });

  test('a slow phone still needs several frames', () {
    final OutlineTracker t = OutlineTracker();
    expect(t.add(_page(), Duration.zero, second).isReady, isFalse);
    expect(t.add(_page(), ms(900), second).isReady, isFalse);
    expect(t.add(_page(), ms(1800), second).isReady, isFalse);
    expect(t.add(_page(), ms(2700), second).isReady, isTrue);
  });
}
