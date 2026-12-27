import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docscanner/app/providers/scan_engine_provider.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/features/camera/application/capture_modes.dart';
import 'package:docscanner/features/camera/application/live_camera_provider.dart';
import 'package:docscanner/features/camera/domain/signature_ink.dart';
import 'package:docscanner/features/scan_review/application/scan_draft_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/data/file_scan_draft_store.dart';
import 'package:docscanner/features/scan_review/domain/scan_draft.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:docscanner/features/system_states/application/device_files_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_device_files.dart';

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  @override
  void cancel() {}
}

class _Engine implements ScanEngine {
  bool isSure = true;
  double confidence = 1;
  List<PageOutline> others = <PageOutline>[];
  final List<List<PagePoint>> cut = <List<PagePoint>>[];

  /// The second card stands upright.
  final List<(int, int)> cards = <(int, int)>[(2022, 1276), (1276, 2022)];

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) => _Task<EdgeFinding>(
    Future<EdgeFinding>.value(
      EdgeFinding(
        edges: PageEdges(
          corners: wholePhoto,
          confidence: confidence,
          isSure: isSure,
          doubt: null,
          others: others,
        ),
        sourceWidth: 3000,
        sourceHeight: 2400,
        timings: const <StageTiming>[],
      ),
    ),
  );

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) {
    cut.add(request.corners);
    final (int w, int h) = cards.removeAt(0);
    return _Task<FlatPage>(
      Future<FlatPage>.value(
        FlatPage(
          jpeg: testJpeg(8, 8),
          width: w,
          height: h,
          proportions: PageProportions(w / h, measured: w / h),
          degrees: 0,
          tiltConfidence: 1,
          timings: const <StageTiming>[],
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  test('a book is divided at its own middle, also when seen at an angle', () {
    final (List<PagePoint>, List<PagePoint>) flat = splitSpread(
      wholePhoto,
      1.5,
    )!;
    expect(flat.$1[1], (x: 0.5, y: 0.0));
    expect(flat.$2.first, flat.$1[1]);
    // Left edge nearer to the camera: its half is larger in the photo.
    final (List<PagePoint>, List<PagePoint>) angled = splitSpread(
      <PagePoint>[(x: 0, y: 0), (x: 1, y: 0.2), (x: 1, y: 0.8), (x: 0, y: 1)],
      1.5,
    )!;
    expect(angled.$1[1].x, greaterThan(0.55));
    // Held upright, the pages are above each other.
    final (List<PagePoint>, List<PagePoint>) tall = splitSpread(
      wholePhoto,
      0.7,
    )!;
    expect(tall.$1[2], (x: 1.0, y: 0.5));
  });

  test('ink is cut out of paper with a shadow; paper is see-through', () {
    const int w = 600, h = 400;
    final math.Random r = math.Random(5);
    final Uint8List p = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        // Light falls off to the right by more than half.
        final double light = 230 * (1 - 0.6 * x / w) + r.nextInt(7) - 3;
        final double wave = 200 + 60 * math.sin(x / 40);
        final bool ink = x > 100 && x < 500 && (y - wave).abs() < 4;
        final int i = (y * w + x) * 4;
        p[i] = (light * (ink ? 0.15 : 1)).round().clamp(0, 255);
        p[i + 1] = (light * (ink ? 0.2 : 1)).round().clamp(0, 255);
        p[i + 2] = (light * (ink ? 0.6 : 1)).round().clamp(0, 255);
        p[i + 3] = 255;
      }
    }
    final SignatureInk ink = SignatureInk.cut(p, w, h)!;
    expect(ink.width, closeTo(410, 12));
    expect(ink.height, closeTo(138, 14));
    int solid = 0, clear = 0;
    for (int i = 3; i < ink.rgba.length; i += 4) {
      if (ink.rgba[i] > 200) {
        solid++;
        expect(ink.rgba[i - 1], greaterThan(ink.rgba[i - 3]), reason: 'blue');
      }
      if (ink.rgba[i] == 0) clear++;
    }
    expect(solid, greaterThan(400 * 6));
    expect(clear / (ink.width * ink.height), greaterThan(0.85));
  });

  test('empty paper and a dark picture are no signature', () {
    expect(
      SignatureInk.cut(
        Uint8List(300 * 200 * 4)..fillRange(0, 300 * 200 * 4, 220),
        300,
        200,
      ),
      isNull,
    );
  });

  group('in a scan', () {
    late Directory root;
    late _Engine engine;
    late FakeDeviceFiles device;
    late ProviderContainer c;

    setUp(() async {
      root = Directory.systemTemp.createTempSync('modes_test');
      engine = _Engine();
      device = FakeDeviceFiles();
      c = ProviderContainer(
        overrides: [
          productionScanDraftStoreProvider.overrideWithValue(
            FileScanDraftStore(() async => root),
          ),
          productionDeviceFilesProvider.overrideWithValue(device),
          scanEngineProvider.overrideWithValue(engine),
        ],
      );
      for (int n = 1; n <= 3; n++) {
        final ScanDraftStore drafts = c.read(scanDraftStoreProvider)!;
        final String id = '$n'.padLeft(32, '0');
        File(await drafts.newPhotoPath(id)).writeAsBytesSync(testJpeg(9, 6));
        c
            .read(scanSessionProvider.notifier)
            .addPhoto(id: id, path: await drafts.keep(id));
      }
    });
    tearDown(() async {
      await c.read(scanDraftStoreProvider)!.settled();
      c.dispose();
      root.deleteSync(recursive: true);
    });
    List<ScanPage> pages() => c.read(scanSessionProvider).pages;

    test('both sides of a card lie on one sheet in real size', () async {
      final List<ScanPage> before = pages();
      expect(
        await c
            .read(captureModesProvider)
            .joinCard(before[1].id, before[2].id),
        isTrue,
      );
      expect(pages(), hasLength(2));
      expect(pages().first.id, before.first.id);
      expect(File(pages().last.photo!.path).existsSync(), isTrue);
      expect(pages().last.photo!.corners, wholePhoto);
      expect(
        device.given.single.$1,
        'sheet 734,850,1011,638 921,1833,638,1011',
      );
      await c.read(scanDraftStoreProvider)!.settled();
      expect(
        root
            .listSync(recursive: true)
            .where((FileSystemEntity e) => e.path.contains('.part')),
        isEmpty,
      );
    });

    test('the outline with the shape of a card is taken', () async {
      // 1500 by 946 of 3000 by 2400 pixels.
      const List<PagePoint> card = <PagePoint>[
        (x: 0.2, y: 0.2), (x: 0.7, y: 0.2), //
        (x: 0.7, y: 0.594), (x: 0.2, y: 0.594),
      ];
      engine
        ..confidence = 0.7
        ..isSure = false
        ..others = const <PageOutline>[
          PageOutline(<PagePoint>[
            (x: 0.2, y: 0.3), (x: 0.7, y: 0.3), //
            (x: 0.7, y: 0.594), (x: 0.2, y: 0.594),
          ], 0.4),
          PageOutline(card, 0.3),
        ];
      final List<ScanPage> before = pages();
      final CaptureModes modes = c.read(captureModesProvider);
      await modes.cropToCard(before.first.id);
      expect(pages().first.photo!.corners, card);
      expect(await modes.joinCard(before[1].id, before[2].id), isTrue);
      expect(engine.cut, <List<PagePoint>>[card, card]);
    });

    test('a card that is not clear stays two pages', () async {
      engine
        ..isSure = false
        ..confidence = 0.2;
      final List<ScanPage> before = pages();
      expect(
        await c
            .read(captureModesProvider)
            .joinCard(before[1].id, before[2].id),
        isFalse,
      );
      expect(pages(), before);
    });

    test('an open book becomes two pages, each with its own photo', () async {
      final List<ScanPage> before = pages();
      expect(
        await c.read(captureModesProvider).splitBook(before[1].id),
        isTrue,
      );
      expect(pages(), hasLength(4));
      final ScanPage left = pages()[1], right = pages()[2];
      expect(left.id, before[1].id);
      expect(left.photo!.corners![1], right.photo!.corners![0]);
      expect(left.photo!.path, isNot(right.photo!.path));
      expect(
        File(right.photo!.path).readAsBytesSync(),
        File(left.photo!.path).readAsBytesSync(),
      );
      expect(pages()[3].id, before[2].id);
    });
  });
}
