@Tags(<String>['perf'])
library;

import 'dart:io';

import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/dev/scan_lab/edge_report.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/real_photos.dart';
import 'support/scene_files.dart';

// Finds the page in real phone photos: the SmartDoc 2015 Challenge 1 frames
// (CC BY 4.0). The set is not part of this project; see
// docs/design_specs/L_W2A_02_edges.md for where it comes from.
//
//   flutter test test/scan_engine/edge_real_photos_test.dart --run-skipped --dart-define=EDGE_REAL=folder/with/metadata.csv.gz
//
//   EDGE_REAL_PARTS=tuning          or heldOut, mixed; several with commas.
//                                   Held-out runs are written down in the spec.
//   EDGE_REAL_OUT=some/file.json    every answer, to look at the photos.

const String _folder = String.fromEnvironment('EDGE_REAL');
const String _parts = String.fromEnvironment('EDGE_REAL_PARTS', defaultValue: 'tuning');
const String _out = String.fromEnvironment('EDGE_REAL_OUT');

void main() {
  testWidgets('finds the page in real photos', (WidgetTester tester) async {
    if (_folder.isEmpty) return markTestSkipped('EDGE_REAL is not set');
    await tester.runAsync(() async {
      final Set<String> parts = _parts.split(',').toSet();
      final List<RealPhoto> photos = realPhotos(_folder)
          .where((RealPhoto p) => parts.contains(p.part.name))
          .toList();
      final List<(EdgeOutcome, PageEdges)> found = await onRealPhotos(photos, _measure);
      void report(String title, String Function(RealPhoto) group, [RealPart? only]) {
        final List<EdgeOutcome> outcomes = <EdgeOutcome>[
          for (int i = 0; i < photos.length; i++)
            if (only == null || photos[i].part == only)
              found[i].$1.inGroup(group(photos[i])),
        ];
        if (outcomes.isEmpty) return;
        debugPrint('\n${EdgeReport(outcomes, version: 1, list: title)}');
      }

      for (final RealPart part in RealPart.values) {
        report('real ${part.name}, by desk', (RealPhoto p) => p.desk, part);
        report('real ${part.name}, by document', (RealPhoto p) => p.kind, part);
      }
      if (parts.length > 1) {
        report('real, all, by desk', (RealPhoto p) => p.desk);
        report('real, all, by document', (RealPhoto p) => p.kind);
      }
      if (_out.isEmpty) return;
      writeJson(_out, <Object>[
        for (int i = 0; i < photos.length; i++)
          <String, Object?>{
            'id': photos[i].id,
            'path': photos[i].path,
            'part': photos[i].part.name,
            'desk': photos[i].desk,
            'truth': cornersToJson(photos[i].corners),
            'found': cornersToJson(found[i].$2.corners),
            'confidence': found[i].$2.confidence,
            'sure': found[i].$2.isSure,
            'doubt': found[i].$2.doubt?.name,
            'overlap': found[i].$1.overlap,
            'error': found[i].$1.meanError,
            'badness': found[i].$1.badness,
          },
      ]);
      expect(File(_out).existsSync(), isTrue);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}

(EdgeOutcome, PageEdges) _measure(RealPhoto photo, RgbImage small, RgbImage large) {
  // All frames of the set are 1920 by 1080, or turned.
  final int width = large.width >= large.height ? 1920 : 1080;
  final int height = large.width >= large.height ? 1080 : 1920;
  final PageEdges found = findPageEdges(small, large: large);
  return (
    EdgeOutcome.of(
      id: photo.id,
      group: photo.desk,
      truths: <List<PagePoint>>[toFractions(photo.corners, width, height)],
      found: found,
      width: width,
      height: height,
    ),
    found,
  );
}
