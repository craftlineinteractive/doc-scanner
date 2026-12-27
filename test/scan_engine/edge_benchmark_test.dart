@Tags(<String>['perf'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/dev/scan_lab/edge_report.dart';
import 'package:docscanner/dev/scan_lab/generator/benchmark_list.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_photographer.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_spec.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scene_files.dart';

// Finds the page in every photo of a list and compares the result with the
// last accepted one. Takes about a minute:
//
//   flutter test test/scan_engine/edge_benchmark_test.dart --run-skipped
//
// Options, each with --dart-define:
//   EDGE_LIST=heldOut    the held-out list. Once per release candidate, and
//                        written down in docs/design_specs/L_W2A_02_edges.md.
//   EDGE_VERSION=2       the older, easier photos, kept for comparison.
//   EDGE_ACCEPT=true     makes this result the accepted one.

const String _list = String.fromEnvironment('EDGE_LIST', defaultValue: 'tuning');
const int _version = int.fromEnvironment(
  'EDGE_VERSION',
  defaultValue: kBenchmarkVersion,
);
const bool _accept = bool.fromEnvironment('EDGE_ACCEPT');

void main() {
  testWidgets('no group of the edge benchmark got worse', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await (FontLoader('Inter')..addFont(interFont())).load();
      final List<SceneSpec> scenes = switch ((_version, _list)) {
        (2, 'heldOut') => kHeldOutScenesV2,
        (2, _) => kTuningScenesV2,
        (_, 'heldOut') => kHeldOutScenes,
        _ => kTuningScenes,
      };
      final List<EdgeOutcome> outcomes = await onScenes(scenes, _measure);
      final EdgeReport report = EdgeReport(
        outcomes,
        version: _version,
        list: _list,
      );
      debugPrint('$report');
      for (final EdgeOutcome o in report.worst()) {
        debugPrint(
          '${o.id.padRight(18)} overlap ${o.overlap.toStringAsFixed(3)}  '
          'confidence ${o.confidence.toStringAsFixed(2)}${o.isSure ? '  SURE' : ''}',
        );
      }
      const JsonEncoder pretty = JsonEncoder.withIndent('  ');
      final File accepted = File('tool/edge_baseline_v$_version.json');
      if (_list != 'tuning') return;
      if (_accept || !accepted.existsSync()) {
        accepted.writeAsStringSync('${pretty.convert(report.toJson())}\n');
        return;
      }
      expect(
        report.regressionsFrom(
          jsonDecode(accepted.readAsStringSync()) as Map<String, Object?>,
        ),
        isEmpty,
      );
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}

EdgeOutcome _measure(SceneSpec spec, ScenePhoto photo) {
  final RgbImage large = RgbImage(photo.rgb, photo.width, photo.height);
  final PageEdges found = findPageEdges(searchCopy(large), large: large);
  return EdgeOutcome.of(
    id: spec.id,
    group: spec.group.name,
    truths: <List<PagePoint>>[
      for (final List<Corner>? page in <List<Corner>?>[
        photo.corners, photo.otherPage, //
      ])
        if (page != null && page.isNotEmpty)
          toFractions(page, photo.width, photo.height),
    ],
    found: found,
    width: photo.width,
    height: photo.height,
  );
}
