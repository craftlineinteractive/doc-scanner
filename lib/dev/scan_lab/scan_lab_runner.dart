import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/scan_engine/data/isolate_scan_engine.dart';
import '../../core/scan_engine/data/scan_worker.dart';
import '../../core/scan_engine/domain/edges/geometry.dart';
import '../../core/scan_engine/domain/scan_failure.dart';
import '../../core/scan_engine/domain/scan_request.dart';
import '../../core/storage/app_directories.dart';
import 'edge_report.dart';
import 'generator/benchmark_list.dart';
import 'generator/flat_page_painter.dart';
import 'generator/scene_photographer.dart';
import 'generator/scene_spec.dart';

/// Stages Scan Lab can run. Later steps add straighten and filters.
enum LabStage {
  edges('Page edges'),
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
    // The photo is shown at preview size, with the outlines on top.
    LabStage.edges || LabStage.preview => ScanTarget.preview,
    LabStage.standard => ScanTarget.full(FullSizeCap.standard),
    LabStage.high => ScanTarget.full(FullSizeCap.high),
    LabStage.max => ScanTarget.full(FullSizeCap.max),
    LabStage.thumbnail => ScanTarget.thumbnail,
  };
}

/// A picture to work on, with its true corners when they are known.
class LabInput {
  const LabInput({
    required this.name,
    required this.bytes,
    this.group,
    this.truths,
  });
  final String name;
  final Uint8List bytes;

  final SceneGroup? group;

  /// The true pages as fractions of the picture: none, one or two. `null` when
  /// nobody knows, as for own files.
  final List<List<PagePoint>>? truths;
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

  /// [input] as a file in the cache, as the camera will hand it over.
  Future<File> fileFor(LabInput input) async {
    final AppDirectories dirs = await AppDirectories.resolveProduction();
    final File file = File('${dirs.cacheDir.path}/scan_lab_photo');
    return file.writeAsBytes(input.bytes, flush: true);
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
      group: spec.group,
      truths: <List<PagePoint>>[
        for (final List<Corner>? page in <List<Corner>?>[
          photo.corners, photo.otherPage, //
        ])
          if (page != null && page.isNotEmpty)
            toFractions(page, photo.width, photo.height),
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

  /// Finds the page, with everything Scan Lab shows about the search.
  Future<EdgeFinding> findEdges(LabInput input, {bool withDetail = true}) =>
      engine
          .findEdges(
            EdgeRequest(
              source: ImageSource.bytes(input.bytes),
              withDetail: withDetail,
              priority: ScanPriority.visible,
              timeout: const Duration(minutes: 1),
            ),
          )
          .result;

  /// The edge strength of the small copy as a picture; light means strong.
  Future<Uint8List> cueImage(EdgeDetail d) {
    final Uint8List rgb = Uint8List(d.strength.length * 3);
    for (int i = 0; i < d.strength.length; i++) {
      rgb.fillRange(i * 3, i * 3 + 3, d.strength[i]);
    }
    return engine
        .submit<Uint8List>(
          PixelsToJpegJob(rgb, d.width, d.height, 90),
          read: (Object? v) =>
              (v! as TransferableTypedData).materialize().asUint8List(),
        )
        .result;
  }

  /// Compares what was found with the true pages; `null` when unknown.
  static EdgeOutcome? judge(String id, LabInput input, EdgeFinding f) {
    final List<List<PagePoint>>? truths = input.truths;
    if (truths == null) return null;
    return EdgeOutcome.of(
      id: id,
      group: input.group!.name,
      truths: truths,
      found: f.edges,
      width: f.sourceWidth,
      height: f.sourceHeight,
      micros: f.searchMicros,
    );
  }

  /// Finds the page in every scene and saves the figures as a file.
  Future<EdgeBenchmark> edgeBenchmark(
    List<SceneSpec> scenes,
    String list,
    bool Function(int done, int total) onProgress,
  ) async {
    final List<EdgeOutcome> outcomes = <EdgeOutcome>[];
    final Map<String, List<int>> stages = <String, List<int>>{};
    final int before = ProcessInfo.currentRss;
    int failed = 0;
    for (int i = 0; i < scenes.length; i++) {
      if (!onProgress(i, scenes.length)) break;
      try {
        final LabInput input = await scene(scenes[i]);
        final EdgeFinding f = await findEdges(input, withDetail: false);
        outcomes.add(judge(scenes[i].id, input, f)!);
        for (final StageTiming t in f.timings) {
          (stages[t.stage] ??= <int>[]).add(t.micros);
        }
      } on ScanException {
        failed++;
      }
    }
    final EdgeReport report = EdgeReport(
      outcomes,
      version: kBenchmarkVersion,
      list: list,
    );
    final AppDirectories dirs = await AppDirectories.resolveProduction();
    final Directory folder = Directory('${dirs.cacheDir.path}/scan_lab_results')
      ..createSync(recursive: true);
    final File file = File('${folder.path}/edges_v${kBenchmarkVersion}_$list.json')
      ..writeAsStringSync(
        jsonEncode(<String, Object>{
          ...report.toJson(),
          'failed': failed,
          'searchMedianMs': report.timeAt(0.5) / 1000,
          'searchSlowest5Ms': report.timeAt(0.95) / 1000,
          'photos': <Object>[
            for (final EdgeOutcome o in outcomes)
              <Object>[o.id, o.overlap, o.confidence, o.isSure, o.meanError],
          ],
        }),
      );
    int middle(List<int> all) => (all..sort())[all.length ~/ 2];
    return EdgeBenchmark(
      report: report,
      failed: failed,
      stageMicros: <String, int>{
        for (final MapEntry<String, List<int>> e in stages.entries)
          e.key: middle(e.value),
      },
      memoryGrowth: ProcessInfo.currentRss - before,
      savedAs: file.uri.pathSegments.last,
    );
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

/// Result of the edge benchmark on this device.
class EdgeBenchmark {
  const EdgeBenchmark({
    required this.report,
    required this.failed,
    required this.stageMicros,
    required this.memoryGrowth,
    required this.savedAs,
  });

  final EdgeReport report;
  final int failed;

  /// Middle time of each stage.
  final Map<String, int> stageMicros;
  final int memoryGrowth;

  /// File name inside the cache folder "scan_lab_results".
  final String savedAs;

  @override
  String toString() =>
      '$report\n'
      'Search: middle ${(report.timeAt(0.5) / 1000).toStringAsFixed(1)} ms, '
      'slowest 5% from ${(report.timeAt(0.95) / 1000).toStringAsFixed(1)} ms, '
      'slowest ${(report.timeAt(1) / 1000).toStringAsFixed(1)} ms\n'
      '${stageMicros.entries.map((MapEntry<String, int> e) => '${e.key} ${(e.value / 1000).toStringAsFixed(1)}').join(' | ')} ms\n'
      'Failed: $failed, memory +${memoryGrowth ~/ 1048576} MB\n'
      'Saved as $savedAs';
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
