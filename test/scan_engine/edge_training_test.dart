@Tags(<String>['perf'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/dev/scan_lab/edge_report.dart';
import 'package:docscanner/dev/scan_lab/generator/benchmark_list.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_photographer.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_spec.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scene_files.dart';

// Step 1 of fitting the numbers in quad_weights.dart: writes the outlines of
// all training scenes with their measures and how much they overlap the page.
//
//   flutter test test/scan_engine/edge_training_test.dart --run-skipped --dart-define=EDGE_TRAINING=some/new/file.jsonl
//   python tool/fit_edge_weights.py some/new/file.jsonl
//   flutter test test/scan_engine/edge_benchmark_test.dart --run-skipped

const String _out = String.fromEnvironment('EDGE_TRAINING');

void main() {
  testWidgets('writes measured outlines of the training scenes', (
    WidgetTester tester,
  ) async {
    // `--run-skipped` for all heavy tests starts this one too.
    if (_out.isEmpty) return markTestSkipped('EDGE_TRAINING is not set');
    await tester.runAsync(() async {
      await (FontLoader('Inter')..addFont(interFont())).load();
      final List<String> rows = await onScenes(
        trainingScenes(scale: 3),
        _measure,
      );
      File(_out).writeAsStringSync('${rows.join('\n')}\n');
    });
  }, timeout: const Timeout(Duration(minutes: 15)));
}

String _measure(SceneSpec spec, ScenePhoto photo) {
  final PageSearch search = PageSearch(
    searchCopy(RgbImage(photo.rgb, photo.width, photo.height)),
  );
  for (final (String _, void Function() run) in search.steps) {
    run();
  }
  final (List<List<PagePoint>> quads, List<List<double>> f) = search.measured();
  final double w = search.image.width.toDouble();
  final double h = search.image.height.toDouble();
  final List<PagePoint> rim = <PagePoint>[
    (x: 0, y: 0), (x: w, y: 0), (x: w, y: h), (x: 0, y: h), //
  ];
  final List<List<PagePoint>> truths = <List<PagePoint>>[
    for (final List<Corner>? page in <List<Corner>?>[
      photo.corners, photo.otherPage, //
    ])
      if (page != null && page.isNotEmpty)
        clipTo(<PagePoint>[
          for (final PagePoint p in toFractions(page, photo.width, photo.height))
            (x: p.x * w - 0.5, y: p.y * h - 0.5),
        ], rim),
  ];
  return jsonEncode(<String, Object>{
    'id': spec.id,
    'group': spec.group.name,
    'measures': f,
    'quads': <Object>[for (final List<PagePoint> q in quads) cornersToJson(q)],
    'overlaps': <double>[
      for (final List<PagePoint> q in quads)
        truths.fold(0, (double best, List<PagePoint> t) {
          final double o = overlapOf(clipTo(q, rim), t);
          return o > best ? o : best;
        }),
    ],
  });
}
