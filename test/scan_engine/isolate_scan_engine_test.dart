import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/scan_engine/data/isolate_scan_engine.dart';
import 'package:docscanner/core/scan_engine/data/scan_worker.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure_message.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/image_bytes.dart';

Matcher _fails(ScanFailure f) => throwsA(
  isA<ScanException>().having((ScanException e) => e.failure, 'failure', f),
);

void _dead(SendPort toMain) => Isolate.exit();

void main() {
  late IsolateScanEngine engine;
  setUp(() => engine = IsolateScanEngine());
  tearDown(() => engine.dispose());

  ScanTask<void> stall(
    int ms, {
    ScanPriority priority = ScanPriority.normal,
    String? key,
    Duration timeout = const Duration(seconds: 20),
  }) => engine.submit<void>(
    StallJob(ms),
    read: (_) {},
    priority: priority,
    replaceKey: key,
    timeout: timeout,
  );

  test('inspects files and bytes; failures are typed', () async {
    final h = await engine.inspect(
      ImageSource.bytes(jpeg(exif: tiff(orientation: 6))),
    );
    expect((h.uprightWidth, h.uprightHeight, h.orientation), (3000, 4000, 6));
    await expectLater(
      engine.inspect(const ImageSource.file('Z:/secret name.jpg')),
      _fails(ScanFailure.unreadable),
    );
    await expectLater(
      engine.inspect(ImageSource.bytes(Uint8List(0))),
      _fails(ScanFailure.empty),
    );
    await expectLater(
      engine.inspect(ImageSource.bytes(Uint8List.fromList('plain text file'.codeUnits))),
      _fails(ScanFailure.unsupportedFormat),
    );
  });

  test('a missing native library is a typed failure, not a crash', () async {
    final ScanTask<EngineImage> task = engine.load(
      LoadRequest(source: ImageSource.bytes(jpeg()), target: ScanTarget.preview),
    );
    await expectLater(task.result, _fails(ScanFailure.engineUnavailable));
    expect(engine.workersStarted, 1, reason: 'the worker survives');
    expect(
      userMessage(appFailureFor(ScanFailure.engineUnavailable)).body,
      'Image tools are not available on this phone.',
    );
  }, skip: Platform.isWindows ? false : 'needs a host without OpenCV');

  test('visible work runs before waiting work, else first in first out', () async {
    final List<String> order = <String>[];
    void track(String name, ScanTask<void> t) =>
        t.result.then((_) => order.add(name));
    track('first', stall(60));
    track('back', stall(1, priority: ScanPriority.background));
    track('normal 1', stall(1));
    track('normal 2', stall(1));
    final ScanTask<void> seen = stall(1, priority: ScanPriority.visible);
    track('visible', seen);
    final ScanTask<void> last = stall(1, priority: ScanPriority.background);
    track('back 2', last);
    await last.result;
    expect(order, <String>['first', 'visible', 'normal 1', 'normal 2', 'back', 'back 2']);
  });

  test('cancel works while waiting and while running', () async {
    final ScanTask<void> running = stall(5000);
    final ScanTask<void> waiting = stall(1);
    waiting.cancel();
    await expectLater(waiting.result, _fails(ScanFailure.cancelled));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final Stopwatch w = Stopwatch()..start();
    running.cancel();
    await expectLater(running.result, _fails(ScanFailure.cancelled));
    await stall(1).result;
    expect(w.elapsedMilliseconds, lessThan(3000), reason: 'did not wait 5 s');
    expect(engine.workersStarted, 1);
  });

  test('only the newest slider value is worked out', () async {
    final List<ScanTask<void>> all = <ScanTask<void>>[
      for (int i = 0; i < 12; i++) stall(20, key: 'slider'),
    ];
    for (final ScanTask<void> t in all.take(11)) {
      await expectLater(t.result, _fails(ScanFailure.cancelled));
    }
    await all.last.result;
  });

  test('a job over its time limit is stopped and the next one works', () async {
    await expectLater(
      stall(60000, timeout: const Duration(milliseconds: 300)).result,
      _fails(ScanFailure.timeout),
    );
    await stall(1).result;
    expect(engine.workersStarted, 2);
  });

  test('a dead worker fails one job and is replaced for the next', () async {
    final ScanTask<void> crash = engine.submit<void>(const CrashJob(), read: (_) {});
    final ScanTask<void> next = stall(1);
    await expectLater(crash.result, _fails(ScanFailure.workerLost));
    await next.result;
    expect(engine.workersStarted, 2);
  });

  test('a worker that cannot start is reported, not waited for', () async {
    final IsolateScanEngine broken = IsolateScanEngine(entryPoint: _dead);
    await expectLater(
      broken.submit<void>(const StallJob(1), read: (_) {}).result,
      _fails(ScanFailure.workerLost),
    );
    await broken.dispose();
  });

  test('too much waiting work: background gives way, then busy', () async {
    stall(500);
    await Future<void>.delayed(Duration.zero);
    final List<ScanTask<void>> back = <ScanTask<void>>[
      for (int i = 0; i < kMaxWaitingJobs; i++)
        stall(1, priority: ScanPriority.background),
    ];
    await expectLater(
      stall(1, priority: ScanPriority.background).result,
      _fails(ScanFailure.busy),
    );
    final ScanTask<void> wanted = stall(1, priority: ScanPriority.visible);
    await expectLater(back.last.result, _fails(ScanFailure.busy));
    await wanted.result;
    expect(engine.waitingCount, lessThanOrEqualTo(kMaxWaitingJobs));
  });

  test('closing the engine ends all work', () async {
    final ScanTask<void> a = stall(5000), b = stall(1);
    await engine.dispose();
    await expectLater(a.result, _fails(ScanFailure.cancelled));
    await expectLater(b.result, _fails(ScanFailure.cancelled));
    await expectLater(stall(1).result, _fails(ScanFailure.cancelled));
  });

  test('failures never carry a path or a name', () {
    for (final ScanFailure f in ScanFailure.values) {
      expect(ScanException(f).toString(), 'ScanException(${f.name})');
      expect(userMessage(appFailureFor(f)).body, isNot(contains('/')));
    }
  });
}
