import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dartcv4/dartcv.dart' as cv;
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/core/scan_engine/data/image_loader.dart';
import 'package:docscanner/core/scan_engine/data/isolate_scan_engine.dart';
import 'package:docscanner/core/scan_engine/data/scan_worker.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/core/scan_engine/domain/icc_to_srgb.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/page_image_store.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/library/data/database_thumbnail_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/scan_engine/support/image_bytes.dart';
import '../test/scan_engine/support/png_writer.dart';

// Needs the real image library, so this runs on an Android device:
//   tool/engine_tests.sh

typedef Rgb = (int, int, int);

/// Upright test picture: four quarters that cannot be confused.
const List<Rgb> _quarters = <Rgb>[
  (220, 40, 40), (40, 180, 60), (50, 70, 210), (235, 200, 40), //
];

/// Decodes with Flutter's own decoder, not with the engine being tested.
Future<({int w, int h, Uint8List rgba})> _decode(Uint8List bytes) async {
  final ui.Codec codec = await ui.instantiateImageCodec(bytes);
  final ui.Image image = (await codec.getNextFrame()).image;
  final ByteData data = (await image.toByteData())!;
  final result = (w: image.width, h: image.height, rgba: data.buffer.asUint8List());
  image.dispose();
  codec.dispose();
  return result;
}

Rgb _at(({int w, int h, Uint8List rgba}) i, double fx, double fy) {
  final int p = ((fy * i.h).floor() * i.w + (fx * i.w).floor()) * 4;
  return (i.rgba[p], i.rgba[p + 1], i.rgba[p + 2]);
}

int _worst(Rgb a, Rgb b) => math.max(
  (a.$1 - b.$1).abs(),
  math.max((a.$2 - b.$2).abs(), (a.$3 - b.$3).abs()),
);

/// JPEG, PNG or WebP from the library, for a picture given pixel by pixel.
Uint8List _encode(String ext, int w, int h, Rgb Function(int x, int y) at) {
  final cv.Mat m = cv.Mat.zeros(h, w, cv.MatType.CV_8UC3);
  final Uint8List d = m.data;
  for (int y = 0, i = 0; y < h; y++) {
    for (int x = 0; x < w; x++, i += 3) {
      final Rgb c = at(x, y);
      d[i] = c.$3;
      d[i + 1] = c.$2;
      d[i + 2] = c.$1;
    }
  }
  final (bool ok, Uint8List bytes) = cv.imencode(ext, m);
  m.dispose();
  expect(ok, isTrue);
  return bytes;
}

/// Large detailed JPEG made without a second big bitmap.
Uint8List _bigJpeg(int w, int h, {bool grey = false}) {
  final cv.Mat small = cv.Mat.zeros(h ~/ 40, w ~/ 40, grey ? cv.MatType.CV_8UC1 : cv.MatType.CV_8UC3);
  final Uint8List d = small.data;
  final math.Random r = math.Random(3);
  for (int i = 0; i < d.length; i++) {
    d[i] = 90 + r.nextInt(120);
  }
  final cv.Mat big = cv.resize(small, (w, h), interpolation: cv.INTER_LINEAR);
  small.dispose();
  final Uint8List jpeg = encodeJpeg(big, 85);
  big.dispose();
  return jpeg;
}

/// Runs [work] and returns the most memory it added, in bytes.
///
/// Android does not let an app reset its own peak counter, so this reads the
/// current use every millisecond. The work is on another isolate, so the
/// timer keeps running; a shorter spike could be missed.
Future<int> _peakDuring(Future<void> Function() work) async {
  final int before = ProcessInfo.currentRss;
  int peak = before, samples = 0;
  final Timer timer = Timer.periodic(const Duration(milliseconds: 1), (_) {
    samples++;
    peak = math.max(peak, ProcessInfo.currentRss);
  });
  await work();
  timer.cancel();
  expect(samples, greaterThan(5), reason: 'too few readings to trust');
  return peak - before;
}

Matcher _fails(ScanFailure f) => throwsA(
  isA<ScanException>().having((ScanException e) => e.failure, 'failure', f),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late IsolateScanEngine engine;
  setUp(() => engine = IsolateScanEngine());
  tearDown(() => engine.dispose());

  Future<EngineImage> load(Uint8List bytes, [ScanTarget target = ScanTarget.preview]) =>
      engine.load(LoadRequest(source: ImageSource.bytes(bytes), target: target)).result;

  void expectQuarters(({int w, int h, Uint8List rgba}) i, String why, [int tolerance = 14]) {
    for (int q = 0; q < 4; q++) {
      final Rgb got = _at(i, q.isEven ? 0.25 : 0.75, q < 2 ? 0.25 : 0.75);
      expect(_worst(got, _quarters[q]), lessThanOrEqualTo(tolerance), reason: '$why quarter $q got $got');
    }
  }

  Rgb quarter(int x, int y, int w, int h) =>
      _quarters[(x * 2 ~/ w) + (y * 2 ~/ h) * 2];

  testWidgets('all 8 orientations are applied exactly once', (_) async {
    const int w = 240, h = 160; // upright
    for (int o = 1; o <= 8; o++) {
      final bool swap = o >= 5;
      final int sw = swap ? h : w, sh = swap ? w : h;
      // For each stored pixel: where it belongs in the upright picture.
      (int, int) upright(int x, int y) => switch (o) {
        1 => (x, y),
        2 => (w - 1 - x, y),
        3 => (w - 1 - x, h - 1 - y),
        4 => (x, h - 1 - y),
        5 => (y, x),
        6 => (w - 1 - y, x),
        7 => (w - 1 - y, h - 1 - x),
        _ => (y, h - 1 - x),
      };
      Rgb stored(int x, int y) {
        final (int ux, int uy) = upright(x, y);
        return quarter(ux, uy, w, h);
      }

      final Uint8List jpeg = withSegments(
        _encode('.jpg', sw, sh, stored),
        exif: tiff(orientation: o),
      );
      final Uint8List png = writePng(
        sw, sh, colourType: 2, exif: tiff(orientation: o, big: true),
        pixel: (int x, int y) {
          final Rgb c = stored(x, y);
          return <int>[c.$1, c.$2, c.$3];
        },
      );
      for (final (String name, Uint8List bytes) in <(String, Uint8List)>[('jpeg', jpeg), ('png', png)]) {
        for (final ScanTarget t in <ScanTarget>[ScanTarget.preview, const ScanTarget(60)]) {
          final EngineImage out = await load(bytes, t);
          final i = await _decode(out.jpeg);
          expect((i.w, i.h), t.longSide == 60 ? (60, 40) : (w, h), reason: '$name $o');
          expect((out.sourceWidth, out.sourceHeight), (w, h));
          expectQuarters(i, '$name orientation $o size ${t.longSide}', 20);
          // Loading the result again must not turn it again.
          expectQuarters(await _decode((await load(out.jpeg)).jpeg), 'again $o', 24);
        }
      }
    }
  });

  testWidgets('formats and colour types', (_) async {
    const int w = 120, h = 80;
    Rgb q(int x, int y) => quarter(x, y, w, h);
    List<int> rgb(int x, int y) => <int>[q(x, y).$1, q(x, y).$2, q(x, y).$3];
    final Map<String, Uint8List> colour = <String, Uint8List>{
      'jpeg': _encode('.jpg', w, h, q),
      'webp': _encode('.webp', w, h, q),
      'png rgb': writePng(w, h, colourType: 2, pixel: rgb),
      'png rgb 16 bit': writePng(w, h, colourType: 2, depth: 16, pixel: rgb),
      'png rgba': writePng(w, h, colourType: 6, pixel: (int x, int y) => <int>[...rgb(x, y), 255]),
      'png palette': writePng(
        w, h, colourType: 3,
        palette: <int>[for (final Rgb c in _quarters) ...<int>[c.$1, c.$2, c.$3]],
        pixel: (int x, int y) => <int>[(x * 2 ~/ w) + (y * 2 ~/ h) * 2],
      ),
    };
    for (final MapEntry<String, Uint8List> e in colour.entries) {
      expectQuarters(await _decode((await load(e.value)).jpeg), e.key);
    }
    // Left half see-through, right half solid 100.
    final Map<String, Uint8List> clear = <String, Uint8List>{
      'rgba': writePng(w, h, colourType: 6, pixel: (int x, _) => <int>[100, 100, 100, x < w ~/ 2 ? 0 : 255]),
      'rgba 16 bit': writePng(w, h, colourType: 6, depth: 16, pixel: (int x, _) => <int>[100, 100, 100, x < w ~/ 2 ? 0 : 255]),
      'grey alpha': writePng(w, h, colourType: 4, pixel: (int x, _) => <int>[100, x < w ~/ 2 ? 0 : 255]),
      'palette alpha': writePng(
        w, h, colourType: 3, palette: <int>[0, 0, 0, 100, 100, 100], transparency: <int>[0],
        pixel: (int x, _) => <int>[x < w ~/ 2 ? 0 : 1],
      ),
    };
    for (final MapEntry<String, Uint8List> e in clear.entries) {
      final i = await _decode((await load(e.value)).jpeg);
      expect(_worst(_at(i, 0.2, 0.5), (255, 255, 255)), lessThan(4), reason: '${e.key}: white behind');
      expect(_worst(_at(i, 0.8, 0.5), (100, 100, 100)), lessThan(5), reason: e.key);
    }
    final i = await _decode((await load(writePng(w, h, colourType: 0, pixel: (int x, _) => <int>[x < 60 ? 30 : 200]))).jpeg);
    expect(_worst(_at(i, 0.2, 0.5), (30, 30, 30)), lessThan(5));
    final grey = await _decode((await load(_bigJpeg(800, 600, grey: true))).jpeg);
    final Rgb g = _at(grey, 0.5, 0.5);
    expect(g.$1 == g.$2 && g.$2 == g.$3, isTrue);
  });

  testWidgets('wide colour becomes sRGB', (_) async {
    final Uint8List icc = iccProfile(kP3Primaries);
    final IccToSrgb p3 = IccToSrgb.parse(icc)!;
    for (final Rgb c in <Rgb>[(200, 60, 60), (60, 190, 80), (70, 80, 200), (180, 180, 180)]) {
      final Uint8List file = withSegments(_encode('.jpg', 64, 64, (_, _) => c), icc: icc);
      final Rgb got = _at(await _decode((await load(file)).jpeg), 0.5, 0.5);
      expect(_worst(got, p3.convert(c.$1, c.$2, c.$3)), lessThanOrEqualTo(3), reason: '$c gave $got');
      // Flutter reads the same profile with its own colour code.
      final Rgb theirs = _at(await _decode(file), 0.5, 0.5);
      debugPrint('ENGINE p3 $c -> $got, Flutter $theirs');
      expect(_worst(got, theirs), lessThanOrEqualTo(4), reason: '$c');
    }
  });

  testWidgets('damaged and foreign files fail by kind, and the worker goes on', (_) async {
    final Uint8List good = _bigJpeg(1200, 900);
    final Uint8List png = writePng(60, 60, colourType: 2, pixel: (_, _) => <int>[9, 9, 9]);
    final Map<Uint8List, ScanFailure> files = <Uint8List, ScanFailure>{
      Uint8List(0): ScanFailure.empty,
      Uint8List.fromList('not a picture at all'.codeUnits): ScanFailure.unsupportedFormat,
      Uint8List.sublistView(good, 0, good.length ~/ 2): ScanFailure.damaged,
      Uint8List.sublistView(good, 0, 300): ScanFailure.damaged,
      Uint8List.sublistView(png, 0, png.length - 20): ScanFailure.damaged,
      jpeg(components: 4): ScanFailure.unsupportedColour,
      jpeg(width: 40000, height: 200): ScanFailure.tooLarge,
      jpeg(width: 0): ScanFailure.empty,
      jpeg(): ScanFailure.damaged,
    };
    for (final MapEntry<Uint8List, ScanFailure> e in files.entries) {
      await expectLater(load(e.key), _fails(e.value));
    }
    // Random damage inside the file: any typed answer is fine, a crash is not.
    final math.Random r = math.Random(11);
    for (int i = 0; i < 60; i++) {
      final Uint8List b = Uint8List.fromList(i.isEven ? good : png);
      for (int k = 0; k < 8; k++) {
        b[r.nextInt(b.length)] = r.nextInt(256);
      }
      try {
        await load(b);
      } on ScanException {
        // Typed.
      }
    }
    expect((await load(good)).width, 1200);
    expect(engine.workersStarted, 1);
  });

  testWidgets('output has no metadata', (_) async {
    final Uint8List gps = Uint8List.fromList(<int>[...tiff(orientation: 6), ...'GPS 51.5 SecretPhone'.codeUnits]);
    final Uint8List file = withSegments(_encode('.jpg', 90, 60, (_, _) => (9, 9, 9)), exif: gps, icc: iccProfile(kP3Primaries));
    for (final ScanTarget t in <ScanTarget>[ScanTarget.preview, ScanTarget.thumbnail]) {
      final String text = String.fromCharCodes((await load(file, t)).jpeg);
      for (final String secret in <String>['Exif', 'GPS', 'Secret', 'ICC_PROFILE']) {
        expect(text.contains(secret), isFalse, reason: secret);
      }
    }
  });

  testWidgets('50 and 108 MP photos stay inside the memory budget', (_) async {
    for (final (int w, int h, bool grey) in <(int, int, bool)>[(8160, 6120, false), (12000, 9000, false)]) {
      final File file = File('${Directory.systemTemp.path}/big.jpg');
      file.writeAsBytesSync(_bigJpeg(w, h, grey: grey));
      for (final (String name, ScanTarget t) in <(String, ScanTarget)>[
        ('detection', ScanTarget.detection),
        ('preview', ScanTarget.preview),
        ('high', ScanTarget.full(FullSizeCap.high)),
        ('max', ScanTarget.full(FullSizeCap.max)),
      ]) {
        final Stopwatch watch = Stopwatch()..start();
        late EngineImage out;
        final int used = await _peakDuring(() async {
          out = await engine.load(LoadRequest(source: ImageSource.file(file.path), target: t, timeout: const Duration(minutes: 2))).result;
        });
        debugPrint(
          'ENGINE big ${w}x$h $name -> ${out.width}x${out.height} ${watch.elapsedMilliseconds} ms '
          'peak +${used ~/ 1048576} MB, app now ${ProcessInfo.currentRss ~/ 1048576} MB [${out.timings.map((StageTiming s) => '${s.stage} ${s.micros ~/ 1000}').join(', ')}]',
        );
        expect(used, lessThan(200 * 1048576), reason: name);
      }
      file.deleteSync();
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('hundreds of runs with errors and cancels keep memory flat', (_) async {
    final Uint8List good = _bigJpeg(2000, 1500);
    final Uint8List bad = Uint8List.sublistView(good, 0, good.length - 500);
    Future<void> rounds(int n) async {
      for (int i = 0; i < n; i++) {
        final ScanTask<EngineImage> task = engine.load(LoadRequest(source: ImageSource.bytes(i % 5 == 3 ? bad : good), target: ScanTarget.preview));
        if (i % 5 == 4) unawaited(Future<void>.delayed(Duration(milliseconds: i % 40), task.cancel));
        try {
          await task.result;
        } on ScanException {
          // Damaged or cancelled, as asked.
        }
      }
    }

    await rounds(100);
    final int start = ProcessInfo.currentRss;
    await rounds(400);
    final int grown = ProcessInfo.currentRss - start;
    final int live = await engine.submit<int>(const LiveImagesJob(), read: (Object? v) => v! as int).result;
    debugPrint('ENGINE repeat 400 runs: memory ${grown ~/ 1048576} MB, images left $live');
    expect(live, 0);
    expect(grown, lessThan(30 * 1048576));
    expect(engine.workersStarted, 1);
  }, timeout: const Timeout(Duration(minutes: 8)));

  /// A light sheet on a dark desk, stored turned the way [orientation] undoes.
  Uint8List sheet(int w, int h, List<PagePoint> quad, int orientation) {
    final List<PageLine> sides = <PageLine>[
      for (int i = 0; i < 4; i++) PageLine.through(quad[i], quad[(i + 1) % 4]),
    ];
    Rgb upright(int x, int y) =>
        sides.every((PageLine s) => s.distance(x.toDouble(), y.toDouble()) <= 0)
        ? (236, 234, 228)
        : (92, 70, 52);
    final bool swap = orientation >= 5;
    return withSegments(
      _encode('.jpg', swap ? h : w, swap ? w : h, (int x, int y) {
        final (int ux, int uy) = switch (orientation) {
          1 => (x, y),
          2 => (w - 1 - x, y),
          3 => (w - 1 - x, h - 1 - y),
          4 => (x, h - 1 - y),
          5 => (y, x),
          6 => (w - 1 - y, x),
          7 => (w - 1 - y, h - 1 - x),
          _ => (y, h - 1 - x),
        };
        return upright(ux, uy);
      }),
      exif: tiff(orientation: orientation),
    );
  }

  const List<PagePoint> quad = <PagePoint>[
    (x: 210, y: 180), (x: 930, y: 240), (x: 1010, y: 1290), (x: 160, y: 1370), //
  ];

  testWidgets('page edges: same corners for every orientation and size', (_) async {
    for (int o = 1; o <= 8; o++) {
      final Uint8List jpeg = sheet(1200, 1600, quad, o);
      for (final EdgeEffort effort in EdgeEffort.values) {
        final EdgeFinding f = await engine
            .findEdges(EdgeRequest(source: ImageSource.bytes(jpeg), effort: effort))
            .result;
        expect((f.sourceWidth, f.sourceHeight), (1200, 1600));
        expect(f.edges.isSure, isTrue, reason: 'orientation $o ${effort.name}');
        expect(f.detail, isNull);
        for (int i = 0; i < 4; i++) {
          expect(f.edges.corners[i].x * 1200, closeTo(quad[i].x, 1.5), reason: '$o corner $i');
          expect(f.edges.corners[i].y * 1600, closeTo(quad[i].y, 1.5), reason: '$o corner $i');
        }
      }
    }
    // A 48 MP photo of the same scene has the same corners, as fractions.
    final cv.Mat small = cv.imdecode(sheet(1200, 1600, quad, 1), cv.IMREAD_COLOR);
    final cv.Mat big = cv.resize(small, (6000, 8000), interpolation: cv.INTER_LINEAR);
    final Uint8List jpeg = encodeJpeg(big, 90);
    small.dispose();
    big.dispose();
    final EdgeFinding f = await engine
        .findEdges(EdgeRequest(source: ImageSource.bytes(jpeg), withDetail: true))
        .result;
    for (int i = 0; i < 4; i++) {
      expect(f.edges.corners[i].x * 1200, closeTo(quad[i].x, 1.5));
      expect(f.edges.corners[i].y * 1600, closeTo(quad[i].y, 1.5));
    }
    expect(f.detail!.strength, hasLength(f.detail!.width * f.detail!.height));
    expect(f.detail!.candidates, isNotEmpty);
  });

  testWidgets('page edges: failures have a kind, cancel stops, memory stays flat', (_) async {
    final Uint8List jpeg = sheet(1200, 1600, quad, 1);
    ScanTask<EdgeFinding> find(Uint8List bytes, {String? key}) => engine.findEdges(
      EdgeRequest(source: ImageSource.bytes(bytes), replaceKey: key),
    );
    await expectLater(find(Uint8List(0)).result, _fails(ScanFailure.empty));
    await expectLater(
      find(Uint8List.fromList(List<int>.filled(4000, 65))).result,
      _fails(ScanFailure.unsupportedFormat),
    );
    // Runs, runs replaced by a newer one, and runs cancelled part way.
    int before = 0, done = 0;
    for (int i = 0; i < 400; i++) {
      if (i % 4 == 1) {
        final ScanTask<EdgeFinding> task = find(jpeg);
        await Future<void>.delayed(Duration(milliseconds: 5 * (i % 13)));
        task.cancel();
        await task.result.then((_) {}, onError: (_) {});
      } else if (i % 4 == 2) {
        final ScanTask<EdgeFinding> old = find(jpeg, key: 'page');
        final Future<EdgeFinding> latest = find(jpeg, key: 'page').result;
        await expectLater(old.result, _fails(ScanFailure.cancelled));
        expect((await latest).edges.isSure, isTrue);
      } else {
        expect((await find(jpeg).result).edges.isSure, isTrue);
      }
      done++;
      if (i == 100) before = ProcessInfo.currentRss;
    }
    final int growth = ProcessInfo.currentRss - before;
    final int live = await engine.submit<int>(const LiveImagesJob(), read: (Object? v) => v! as int).result;
    debugPrint('ENGINE edges: $done runs, memory ${growth ~/ 1048576} MB more than after 100');
    expect(live, 0);
    expect(growth, lessThan(40 * 1048576));
    expect(engine.workersStarted, 1);
  });

  testWidgets('the UI isolate is not held up, on a quiet and a busy device', (_) async {
    final File photo = File('${Directory.systemTemp.path}/ui.jpg');
    photo.writeAsBytesSync(_bigJpeg(4000, 3000));
    final ImageSource source = ImageSource.file(photo.path);
    final ScanTarget target = ScanTarget.full(FullSizeCap.high);

    /// Share of the time spent in waits longer than two frames. One long wait
    /// proves nothing: the emulator itself pauses now and then, also when the
    /// engine does nothing.
    Future<double> blocked(String name, Future<void> Function() once) async {
      final List<int> gaps = <int>[];
      final Stopwatch gap = Stopwatch()..start();
      void read() {
        gaps.add(gap.elapsedMilliseconds);
        gap.reset();
      }

      final Timer timer = Timer.periodic(const Duration(milliseconds: 4), (_) => read());
      final Stopwatch all = Stopwatch()..start();
      while (all.elapsedMilliseconds < 4000) {
        await once();
      }
      timer.cancel();
      read();
      gaps.sort();
      final int long = gaps.where((int g) => g > 32).fold(0, (int a, int b) => a + b);
      debugPrint('ENGINE waits $name: 99% under ${gaps[(gaps.length * 0.99).floor()]} ms, longest ${gaps.last} ms, $long ms in long waits');
      return long / all.elapsedMilliseconds;
    }

    Future<void> onWorker() => engine.load(LoadRequest(source: source, target: target)).result;
    await onWorker();
    expect(await blocked('quiet', onWorker), lessThan(0.1));
    final List<Process> hogs = <Process>[
      for (int i = 0; i < 8; i++)
        await Process.start('/system/bin/sh', <String>['-c', 'while :; do :; done']),
    ];
    try {
      expect(await blocked('busy', onWorker), lessThan(0.1));
    } finally {
      for (final Process p in hogs) {
        p.kill(ProcessSignal.sigkill);
      }
    }
    // The same work on this isolate must be caught.
    expect(
      await blocked('blocking on purpose', () => loadImage(source, target, () async {})),
      greaterThan(0.5),
    );
    photo.deleteSync();
  });

  testWidgets('a stored page gets a real thumbnail; its original stays', (_) async {
    final Directory root = await Directory.systemTemp.createTemp('thumbs');
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    final Vault vault = Vault(
      directories: AppDirectories.fromRoots(
        supportDir: Directory('${root.path}/s'),
        cacheDir: Directory('${root.path}/c'),
      ),
      freeSpaceSource: const UnknownFreeSpace(),
    );
    final IdGenerator ids = IdGenerator();
    final String doc = ids.nextId(), page = ids.nextId();
    final Uint8List original = withSegments(
      _encode('.jpg', 1200, 800, (int x, int y) => quarter(x, y, 1200, 800)),
      exif: tiff(orientation: 1),
    );
    final String path = await PageImageStore(vault).saveOriginal(doc, page, original);
    await db.documentsDao.createWithPages(
      id: doc, title: 'A', pages: <NewPageInput>[NewPageInput(originalRelPath: path)], //
    );
    final Uint8List thumb = (await DatabaseThumbnailRepository(
      db: db, vault: () async => vault, engine: engine, //
    ).forDocument(doc))!;
    final i = await _decode(thumb);
    expect(math.max(i.w, i.h), 320);
    expectQuarters(i, 'thumbnail', 20);
    expect(await vault.readBytes(path), original, reason: 'byte for byte');
    final PageRow row = (await db.pagesDao.firstPage(doc))!;
    expect(await vault.readBytes(row.thumbRelPath!), thumb);
    debugPrint('ENGINE thumbnail ${thumb.length} bytes');
    await db.close();
    await root.delete(recursive: true);
  });

  testWidgets('HEIC is recognised before decoding', (_) async {
    final Uint8List heic = Uint8List.fromList(<int>[0, 0, 0, 24, ...'ftypheic'.codeUnits, ...List<int>.filled(300, 0)]);
    await expectLater(load(heic), _fails(ScanFailure.needsPlatformDecoder));
  });
}
