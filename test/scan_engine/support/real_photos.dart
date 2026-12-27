import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edge_finder.dart';

import 'scene_files.dart';

/// Which share of the real photos a photo belongs to.
///
/// Neither a document nor a desk is in both the first two, so a good held-out
/// result cannot come from having seen the same page or the same table.
enum RealPart {
  /// May be looked at and tuned on.
  tuning,

  /// For reports only.
  heldOut,

  /// A tuning document on a held-out desk or the other way round. Only used
  /// for the first measurement, before anything was changed.
  mixed,
}

/// One frame of the SmartDoc 2015 set. Nothing of that set is in this project.
class RealPhoto {
  const RealPhoto({
    required this.path,
    required this.desk,
    required this.document,
    required this.kind,
    required this.part,
    required this.frame,
    required this.corners,
  });

  final String path;

  /// `background01` to `background05`.
  final String desk;

  /// Such as `letter003`.
  final String document;

  /// The document without its number.
  final String kind;
  final RealPart part;
  final int frame;

  /// In pixels of the frame: top left, top right, bottom right, bottom left.
  final List<PagePoint> corners;

  String get id => '${desk.replaceFirst('background', 'desk')}-$document-$frame';
}

/// The fixed sample from the unpacked set in [folder]: [perClip] frames of
/// each of the 150 clips, evenly spread over the clip.
///
/// Documents 1 to 3 of each kind on desks 1, 2 and 4 are for tuning; documents
/// 4 and 5 on desks 3 and 5 are held out. Chosen before any photo was looked
/// at, but after a first measurement had shown that desks 4 and 5 are the hard
/// ones: with both held out there would be nothing to learn from.
List<RealPhoto> realPhotos(String folder, {int perClip = 5}) {
  final List<String> lines = const LineSplitter().convert(
    utf8.decode(gzip.decode(File('$folder/metadata.csv.gz').readAsBytesSync())),
  );
  final List<String> names = lines.first.split(',');
  final Map<String, List<Map<String, String>>> clips =
      <String, List<Map<String, String>>>{};
  for (final String line in lines.skip(1)) {
    final Map<String, String> row = Map<String, String>.fromIterables(
      names,
      line.split(','),
    );
    clips
        .putIfAbsent('${row['bg_name']}/${row['model_name']}', () => <Map<String, String>>[])
        .add(row);
  }
  final List<RealPhoto> out = <RealPhoto>[];
  for (final String clip in clips.keys.toList()..sort()) {
    final List<Map<String, String>> frames = clips[clip]!
      ..sort((Map<String, String> a, Map<String, String> b) =>
          int.parse(a['frame_index']!).compareTo(int.parse(b['frame_index']!)));
    for (int i = 0; i < perClip; i++) {
      final Map<String, String> row = frames[(i + 0.5) * frames.length ~/ perClip];
      PagePoint corner(String name) =>
          (x: double.parse(row['${name}_x']!), y: double.parse(row['${name}_y']!));
      final String desk = row['bg_name']!, document = row['model_name']!;
      final bool tuningDesk = !desk.endsWith('3') && !desk.endsWith('5');
      final bool tuningPage = int.parse(document.substring(document.length - 1)) <= 3;
      out.add(
        RealPhoto(
          path: '$folder/${row['image_path']}',
          desk: desk,
          document: document,
          kind: document.replaceAll(RegExp(r'\d+$'), ''),
          part: tuningDesk && tuningPage
              ? RealPart.tuning
              : !tuningDesk && !tuningPage
              ? RealPart.heldOut
              : RealPart.mixed,
          frame: int.parse(row['frame_index']!),
          corners: <PagePoint>[corner('tl'), corner('tr'), corner('br'), corner('bl')],
        ),
      );
    }
  }
  return out;
}

/// Opens each photo, makes the copies the app makes, and hands them to [work]
/// on another isolate. Results come back in order.
Future<List<R>> onRealPhotos<R>(
  List<RealPhoto> photos,
  R Function(RealPhoto photo, RgbImage small, RgbImage large) work, {
  int workers = 6,
}) async {
  final List<R?> out = List<R?>.filled(photos.length, null);
  int next = 0;
  await Future.wait(<Future<void>>[
    for (int w = 0; w < workers; w++)
      () async {
        while (next < photos.length) {
          final int i = next++;
          final RealPhoto photo = photos[i];
          final ui.Codec codec = await ui.instantiateImageCodec(
            File(photo.path).readAsBytesSync(),
          );
          final ui.Image image = (await codec.getNextFrame()).image;
          codec.dispose();
          final int width = image.width, height = image.height;
          final TransferableTypedData data = TransferableTypedData.fromList(
            <TypedData>[(await image.toByteData())!],
          );
          image.dispose();
          out[i] = await Isolate.run(() {
            final Uint8List rgba = data.materialize().asUint8List();
            final Uint8List rgb = Uint8List(width * height * 3);
            for (int p = 0, q = 0; q < rgb.length; p += 4, q += 3) {
              rgb[q] = rgba[p];
              rgb[q + 1] = rgba[p + 1];
              rgb[q + 2] = rgba[p + 2];
            }
            final RgbImage full = RgbImage(rgb, width, height);
            final int long = width > height ? width : height;
            return work(
              photo,
              searchCopy(full),
              long <= 1600
                  ? full
                  : shrink(full, (width * 1600 / long).round(), (height * 1600 / long).round()),
            );
          });
        }
      }(),
  ]);
  return out.cast<R>();
}
