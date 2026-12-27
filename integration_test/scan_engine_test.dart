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
import 'package:docscanner/core/scan_engine/domain/crop/crop_geometry.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/core/scan_engine/domain/icc_to_srgb.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/look/page_look.dart';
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

  // A page of 210 by 297 seen at an angle by a real camera, in a 12 MP photo.
  final List<PagePoint> seen = <PagePoint>[
    for (final (double x, double y) in const <(double, double)>[(-105, -148.5), (105, -148.5), (105, 148.5), (-105, 148.5)])
      () {
        const double down = 15 * math.pi / 180, side = -7 * math.pi / 180, focus = 3120;
        final double x1 = x * math.cos(side), z1 = -x * math.sin(side);
        final double y1 = y * math.cos(down) - z1 * math.sin(down);
        final double z2 = y * math.sin(down) + z1 * math.cos(down) + 330;
        return (x: 1500 + focus * x1 / z2, y: 2000 + focus * y1 / z2);
      }(),
  ];
  final PlaneMap toPage = PlaneMap.between(seen, const <PagePoint>[
    (x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1), //
  ])!;
  const List<double> dots = <double>[0.12, 0.5, 0.88];

  /// Nine round marks, fine stripes in one patch and rows of dashes turned by
  /// [degrees].
  Uint8List photo(double degrees) {
    final double cs = math.cos(degrees * math.pi / 180), sn = math.sin(degrees * math.pi / 180);
    return _encode('.jpg', 3000, 4000, (int x, int y) {
      final PagePoint p = toPage.apply((x: x + 0.5, y: y + 0.5));
      if (p.x < 0 || p.y < 0 || p.x > 1 || p.y > 1) return (70, 60, 50);
      final double mx = p.x * 210, my = p.y * 297;
      for (final double dx in dots) {
        for (final double dy in dots) {
          final double a = mx - dx * 210, b = my - dy * 297;
          if (a * a + b * b < 9) return (20, 20, 20);
        }
      }
      if (p.x > 0.2 && p.x < 0.42 && p.y > 0.2 && p.y < 0.42) {
        // Two lines for each millimetre, about 5 pixels of the photo each.
        final int v = (140 + 90 * math.sin(mx * 2 * math.pi * 2)).round();
        return (v, v, v);
      }
      if (p.y > 0.55 && p.y < 0.83) {
        final double tx = (mx - 105) * cs + (my - 148.5) * sn;
        final double ty = -(mx - 105) * sn + (my - 148.5) * cs;
        if (ty % 7 < 2.4 && (tx * 0.7).floor() % 6 != 0) return (60, 60, 60);
      }
      return (236, 234, 228);
    });
  }

  FlattenRequest flatten(Uint8List bytes, {ScanTarget? target, double? degrees, int turns = 0, PageLook look = PageLook.original}) => FlattenRequest(
    source: ImageSource.bytes(bytes),
    corners: <PagePoint>[for (final PagePoint p in seen) (x: p.x / 3000, y: p.y / 4000)],
    target: target ?? ScanTarget.full(FullSizeCap.high),
    degrees: degrees,
    quarterTurns: turns,
    look: look,
  );

  testWidgets('a 12 MP page is cut out flat, in shape, sharp and in time', (_) async {
    final Uint8List bytes = photo(0);
    for (int warm = 0; warm < 2; warm++) {
      await engine.flatten(flatten(bytes)).result;
    }
    for (final (String name, ScanTarget target, double sharp) in <(String, ScanTarget, double)>[
      ('high', ScanTarget.full(FullSizeCap.high), 0.9),
      ('standard', ScanTarget.full(FullSizeCap.standard), 0.55),
    ]) {
      final Stopwatch watch = Stopwatch()..start();
      late FlatPage flat;
      final int used = await _peakDuring(() async {
        flat = await engine.flatten(flatten(bytes, target: target)).result;
      });
      final int ms = watch.elapsedMilliseconds;
      final ({int w, int h, Uint8List rgba}) got = await _decode(flat.jpeg);
      expect((got.w, got.h), (flat.width, flat.height));
      double off = 0;
      for (final double dx in dots) {
        for (final double dy in dots) {
          double sx = 0, sy = 0;
          int n = 0;
          final int r = got.w ~/ 40;
          for (int y = (dy * got.h).round() - r; y < dy * got.h + r; y++) {
            for (int x = (dx * got.w).round() - r; x < dx * got.w + r; x++) {
              if (got.rgba[(y * got.w + x) * 4] < 45) {
                sx += x + 0.5;
                sy += y + 0.5;
                n++;
              }
            }
          }
          expect(n, greaterThan(50), reason: 'mark $dx $dy');
          off += math.sqrt(math.pow(sx / n / got.w - dx, 2) + math.pow(sy / n / got.h - dy, 2)) / 9;
        }
      }
      // Contrast of the fine stripes, as a share of what the photo has.
      int low = 255, high = 0;
      final int row = (0.31 * got.h).round();
      for (int x = (0.24 * got.w).round(); x < 0.38 * got.w; x++) {
        final int v = got.rgba[(row * got.w + x) * 4];
        low = math.min(low, v);
        high = math.max(high, v);
      }
      final double kept = (high - low) / 180;
      debugPrint(
        'ENGINE flatten $name ${flat.width}x${flat.height} $ms ms peak +${used ~/ 1048576} MB, marks off '
        '${(off * 100).toStringAsFixed(3)}%, stripes ${(kept * 100).round()}%, measured '
        '${flat.proportions.measured.toStringAsFixed(4)}, turned ${flat.degrees.toStringAsFixed(2)} '
        '[${flat.timings.map((StageTiming s) => '${s.stage} ${s.micros ~/ 1000}').join(', ')}]',
      );
      expect(off, lessThan(0.01));
      expect(flat.proportions.standard, StandardPage.a4);
      expect(flat.width / flat.height, closeTo(210 / 297, 210 / 297 * 0.015));
      expect(flat.degrees, 0, reason: 'a straight page stays as it is');
      expect(kept, greaterThan(sharp));
      expect(used, lessThan(200 * 1048576));
      if (!kDebugMode) expect(ms, lessThan(1500));
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('12 MP photo to finished page with every filter; preview matches', (_) async {
    final Uint8List bytes = photo(0);
    await engine.flatten(flatten(bytes, look: const PageLook(PageFilter.enhance))).result;
    final FlatPage small = await engine.flatten(flatten(bytes, target: ScanTarget.preview)).result;
    for (final PageFilter f in PageFilter.values) {
      final PageLook look = PageLook(f);
      final Stopwatch watch = Stopwatch()..start();
      late FlatPage page;
      final int used = await _peakDuring(() async {
        page = await engine.flatten(flatten(bytes, look: look, degrees: small.degrees)).result;
      });
      final int ms = watch.elapsedMilliseconds;
      watch.reset();
      final EngineImage preview = await engine
          .load(LoadRequest(source: ImageSource.bytes(small.jpeg), target: ScanTarget.preview, look: look))
          .result;
      final int previewMs = watch.elapsedMilliseconds;
      final ({int w, int h, Uint8List rgba}) a = await _decode(page.jpeg), b = await _decode(preview.jpeg);
      // Mean of areas of 1/60 of the page, as the eye sees it from afar.
      double sum = 0;
      List<double> area(({int w, int h, Uint8List rgba}) p, int cx, int cy) {
        final List<double> c = <double>[0, 0, 0];
        int n = 0;
        for (int y = cy * p.h ~/ 60; y < (cy + 1) * p.h ~/ 60; y++) {
          for (int x = cx * p.w ~/ 60; x < (cx + 1) * p.w ~/ 60; x++, n++) {
            for (int k = 0; k < 3; k++) {
              c[k] += p.rgba[(y * p.w + x) * 4 + k];
            }
          }
        }
        return <double>[for (final double v in c) v / n];
      }

      for (int y = 0; y < 60; y++) {
        for (int x = 0; x < 60; x++) {
          final List<double> p = area(a, x, y), q = area(b, x, y);
          for (int k = 0; k < 3; k++) {
            sum += (p[k] - q[k]).abs() / 10800;
          }
        }
      }
      debugPrint(
        'ENGINE chain ${f.name} ${page.width}x${page.height} $ms ms peak +${used ~/ 1048576} MB, preview $previewMs ms, '
        'preview differs by ${sum.toStringAsFixed(1)} of 255 '
        '[${page.timings.map((StageTiming s) => '${s.stage} ${s.micros ~/ 1000}').join(', ')}]',
      );
      expect(sum, lessThan(6), reason: f.name);
      expect(used, lessThan(200 * 1048576));
      if (!kDebugMode) expect(ms, lessThan(2500));
    }
    final ScanTask<FlatPage> gone = engine.flatten(flatten(bytes, look: const PageLook(PageFilter.vivid)));
    Future<void>.delayed(const Duration(milliseconds: 250), gone.cancel);
    await expectLater(gone.result, _fails(ScanFailure.cancelled));
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('100 full pages in a row keep memory flat', (_) async {
    final Uint8List bytes = photo(0);
    int before = 0, highest = 0;
    final Stopwatch watch = Stopwatch()..start();
    for (int i = 0; i < 100; i++) {
      if (i == 50) {
        await expectLater(
          engine.flatten(flatten(Uint8List.sublistView(bytes, 0, 5000), look: const PageLook(PageFilter.enhance))).result,
          throwsA(isA<ScanException>()),
        );
      }
      await engine.flatten(flatten(bytes, look: PageLook(PageFilter.values[1 + i % 4]))).result;
      if (i == 15) before = ProcessInfo.currentRss;
      highest = math.max(highest, ProcessInfo.currentRss);
    }
    final int growth = ProcessInfo.currentRss - before;
    final int live = await engine.submit<int>(const LiveImagesJob(), read: (Object? v) => v! as int).result;
    debugPrint(
      'ENGINE 100 pages in ${watch.elapsed.inSeconds} s, memory ${growth ~/ 1048576} MB more than after 15, '
      'highest ${highest ~/ 1048576} MB, images left $live',
    );
    expect(live, 0);
    expect(growth, lessThan(60 * 1048576));
    expect(engine.workersStarted, 1);
  }, timeout: const Timeout(Duration(minutes: 8)));

  testWidgets('crooked print is turned back; quarter turns and cancel work', (_) async {
    final Uint8List bytes = photo(2);
    final FlatPage flat = await engine.flatten(flatten(bytes, target: const ScanTarget(1600))).result;
    debugPrint('ENGINE tilt of 2: turned ${flat.degrees.toStringAsFixed(2)}, sure ${flat.tiltConfidence.toStringAsFixed(2)}');
    expect(flat.degrees, closeTo(-2, 0.3));
    final FlatPage again = await engine.flatten(flatten(flat.jpeg, target: const ScanTarget(1600), degrees: 0)).result;
    expect(again.degrees, 0);
    final FlatPage turned = await engine.flatten(flatten(bytes, target: const ScanTarget(800), degrees: 0, turns: 1)).result;
    expect(turned.width, greaterThan(turned.height));
    final ScanTask<FlatPage> gone = engine.flatten(flatten(bytes));
    Future<void>.delayed(const Duration(milliseconds: 60), gone.cancel);
    await expectLater(gone.result, _fails(ScanFailure.cancelled));
    await expectLater(
      engine.flatten(FlattenRequest(source: ImageSource.bytes(bytes), corners: seen.reversed.map((PagePoint p) => (x: p.x / 3000, y: p.y / 4000)).toList(), target: ScanTarget.preview)).result,
      _fails(ScanFailure.internal),
    );
    expect(await engine.submit<int>(const LiveImagesJob(), read: (Object? v) => v! as int).result, 0);
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('50 and 108 MP photos are cut out inside the memory budget', (_) async {
    for (final (int w, int h) in <(int, int)>[(8160, 6120), (12000, 9000)]) {
      final Uint8List bytes = _bigJpeg(w, h);
      late FlatPage flat;
      final Stopwatch watch = Stopwatch()..start();
      final int used = await _peakDuring(() async {
        flat = await engine.flatten(FlattenRequest(
          source: ImageSource.bytes(bytes),
          corners: const <PagePoint>[(x: 0.05, y: 0.06), (x: 0.94, y: 0.03), (x: 0.96, y: 0.95), (x: 0.03, y: 0.92)],
          target: ScanTarget.full(FullSizeCap.max), timeout: const Duration(minutes: 1), //
        )).result;
      });
      debugPrint('ENGINE flatten big ${w}x$h -> ${flat.width}x${flat.height} ${watch.elapsedMilliseconds} ms peak +${used ~/ 1048576} MB');
      expect(used, lessThan(200 * 1048576));
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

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
