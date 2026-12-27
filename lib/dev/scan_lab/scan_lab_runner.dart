import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/scan_engine/data/isolate_scan_engine.dart';
import '../../core/scan_engine/data/scan_worker.dart';
import '../../core/scan_engine/domain/scan_failure.dart';
import '../../core/scan_engine/domain/scan_request.dart';
import '../../core/storage/app_directories.dart';
import 'generator/benchmark_list.dart';
import 'generator/flat_page_painter.dart';
import 'generator/quad_score.dart';
import 'generator/scene_photographer.dart';
import 'generator/scene_spec.dart';

/// Stages Scan Lab can run. Later steps add edges, straighten and filters.
enum LabStage {
  detection('Detection copy'),
  preview('Preview'),
  standard('Full, Standard'),
  high('Full, High'),
  max('Full, Max'),
  thumbnail('Thumbnail');

  const LabStage(this.label);
  final String label;

  ScanTarget get target => switch (this) {
    LabStage.detection => ScanTarget.detection,
    LabStage.preview => ScanTarget.preview,
    LabStage.standard => ScanTarget.full(FullSizeCap.standard),
    LabStage.high => ScanTarget.full(FullSizeCap.high),
    LabStage.max => ScanTarget.full(FullSizeCap.max),
    LabStage.thumbnail => ScanTarget.thumbnail,
  };
}

/// A picture to work on, with its true corners when they are known.
class LabInput {
  const LabInput({required this.name, required this.bytes, this.corners});
  final String name;
  final Uint8List bytes;

  /// As fractions of the picture's width and height.
  final List<Corner>? corners;
}

class LabResult {
  const LabResult({
    required this.image,
    required this.totalMs,
    required this.peakBytes,
  });
  final EngineImage image;
  final int totalMs;

  /// Extra memory at the highest reading, taken every millisecond.
  final int peakBytes;
}

/// Runs scenes, files and the benchmark through the real engine.
class ScanLabRunner {
  final IsolateScanEngine engine = IsolateScanEngine();

  Future<void> dispose() => engine.dispose();

  /// Images in the app's own `scan_lab` cache folder.
  Future<List<File>> files() async {
    final AppDirectories dirs = await AppDirectories.resolveProduction();
    final Directory folder = Directory('${dirs.cacheDir.path}/scan_lab');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    return folder.listSync().whereType<File>().toList()
      ..sort((File a, File b) => a.path.compareTo(b.path));
  }

  Future<LabInput> scene(SceneSpec spec) async {
    final Uint8List page = await paintFlatPage(spec.page, spec.seed);
    final ScenePhoto photo = await Isolate.run(() => photograph(spec, page));
    final Uint8List jpeg = await engine
        .submit<Uint8List>(
          PixelsToJpegJob(photo.rgb, photo.width, photo.height, spec.jpegQuality),
          read: (Object? v) =>
              (v! as TransferableTypedData).materialize().asUint8List(),
        )
        .result;
    return LabInput(
      name: '${spec.id}  ${spec.page.name} on ${spec.background.name}',
      bytes: jpeg,
      corners: <Corner>[
        for (final Corner c in photo.corners)
          (x: c.x / photo.width, y: c.y / photo.height),
      ],
    );
  }

  Future<LabResult> run(LabInput input, LabStage stage) async {
    // Android hides the app's peak counter, so read the use every millisecond.
    final int before = ProcessInfo.currentRss;
    int peak = before;
    final Timer timer = Timer.periodic(const Duration(milliseconds: 1), (_) {
      peak = math.max(peak, ProcessInfo.currentRss);
    });
    final Stopwatch watch = Stopwatch()..start();
    try {
      final EngineImage image = await engine
          .load(
            LoadRequest(
              source: ImageSource.bytes(input.bytes),
              target: stage.target,
              priority: ScanPriority.visible,
              timeout: const Duration(minutes: 1),
            ),
          )
          .result;
      return LabResult(
        image: image,
        totalMs: watch.elapsedMilliseconds,
        peakBytes: peak - before,
      );
    } finally {
      timer.cancel();
    }
  }

  /// Runs a whole list. [onProgress] returns false to stop early.
  Future<BenchmarkSummary> benchmark(
    List<SceneSpec> scenes,
    LabStage stage,
    bool Function(int done, int total) onProgress,
  ) async {
    final List<int> times = <int>[];
    final Map<String, int> failures = <String, int>{};
    int peak = 0, bytes = 0, wrongSize = 0, done = 0;
    for (final SceneSpec spec in scenes) {
      if (!onProgress(done, scenes.length)) break;
      try {
        final LabResult r = await run(await scene(spec), stage);
        times.add(r.totalMs);
        peak = math.max(peak, r.peakBytes);
        bytes += r.image.jpeg.length;
        final int side = math.max(r.image.width, r.image.height);
        final int want = math.min(
          stage.target.longSide,
          math.max(spec.width, spec.height),
        );
        if (side != want) wrongSize++;
      } on ScanException catch (e) {
        failures.update(e.failure.name, (int n) => n + 1, ifAbsent: () => 1);
      }
      done++;
    }
    times.sort();
    return BenchmarkSummary(
      stage: stage,
      scenes: done,
      medianMs: times.isEmpty ? 0 : times[times.length ~/ 2],
      p95Ms: times.isEmpty ? 0 : times[(times.length * 0.95).floor()],
      peakBytes: peak,
      averageBytes: times.isEmpty ? 0 : bytes ~/ times.length,
      wrongSize: wrongSize,
      failures: failures,
    );
  }
}

class BenchmarkSummary {
  const BenchmarkSummary({
    required this.stage,
    required this.scenes,
    required this.medianMs,
    required this.p95Ms,
    required this.peakBytes,
    required this.averageBytes,
    required this.wrongSize,
    required this.failures,
  });

  final LabStage stage;
  final int scenes;
  final int medianMs;
  final int p95Ms;
  final int peakBytes;
  final int averageBytes;
  final int wrongSize;
  final Map<String, int> failures;

  @override
  String toString() =>
      'List v$kBenchmarkVersion, ${stage.label}, $scenes scenes\n'
      'Time: middle $medianMs ms, slowest 5% from $p95Ms ms\n'
      'Peak memory: +${peakBytes ~/ 1048576} MB, '
      'result ${averageBytes ~/ 1024} KB on average\n'
      'Wrong size: $wrongSize, failed: ${failures.isEmpty ? 0 : failures}';
}
