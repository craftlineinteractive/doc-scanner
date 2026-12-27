import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';
import 'package:docscanner/dev/scan_lab/generator/flat_page_painter.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_photographer.dart';
import 'package:docscanner/dev/scan_lab/generator/scene_spec.dart';

/// Photographs [scenes] on several isolates and hands each photo to [work],
/// which runs on that isolate. Results come back in the order of [scenes].
Future<List<R>> onScenes<R>(
  List<SceneSpec> scenes,
  R Function(SceneSpec spec, ScenePhoto photo) work, {
  int workers = 8,
}) async {
  final List<R?> out = List<R?>.filled(scenes.length, null);
  int next = 0;
  await Future.wait(<Future<void>>[
    for (int w = 0; w < workers; w++)
      () async {
        while (next < scenes.length) {
          final int i = next++;
          final SceneSpec spec = scenes[i];
          final TransferableTypedData page = TransferableTypedData.fromList(
            <Uint8List>[await paintFlatPage(spec.page, spec.seed)],
          );
          out[i] = await Isolate.run(
            () => work(
              spec,
              photograph(spec, page.materialize().asUint8List()),
            ),
          );
        }
      }(),
  ]);
  return out.cast<R>();
}

/// Loads the app font, so test pages have real letters and not blocks.
Future<ByteData> interFont() async => ByteData.sublistView(
  File('assets/google_fonts/Inter-Regular.ttf').readAsBytesSync(),
);

List<List<double>> cornersToJson(List<Corner> c) => <List<double>>[
  for (final Corner p in c) <double>[p.x, p.y],
];

void writeJson(String path, Object? value) =>
    File(path).writeAsStringSync(jsonEncode(value));

/// A smaller copy: each pixel is the mean of the area it covers.
RgbImage shrink(RgbImage image, int width, int height) {
  final Uint8List p = image.rgb, out = Uint8List(width * height * 3);
  int at = 0;
  for (int y = 0; y < height; y++) {
    final int y0 = y * image.height ~/ height;
    final int y1 = ((y + 1) * image.height / height).ceil();
    for (int x = 0; x < width; x++) {
      final int x0 = x * image.width ~/ width;
      final int x1 = ((x + 1) * image.width / width).ceil();
      int r = 0, g = 0, b = 0;
      for (int j = y0; j < y1; j++) {
        int q = (j * image.width + x0) * 3;
        for (int i = x0; i < x1; i++, q += 3) {
          r += p[q];
          g += p[q + 1];
          b += p[q + 2];
        }
      }
      final int n = (y1 - y0) * (x1 - x0);
      out[at++] = (r + n ~/ 2) ~/ n;
      out[at++] = (g + n ~/ 2) ~/ n;
      out[at++] = (b + n ~/ 2) ~/ n;
    }
  }
  return RgbImage(out, width, height);
}

/// Copy for the edge search, 512 pixels on the long side.
RgbImage searchCopy(RgbImage image) {
  final int longSide = image.width > image.height ? image.width : image.height;
  return shrink(
    image,
    (image.width * 512 / longSide).round(),
    (image.height * 512 / longSide).round(),
  );
}
