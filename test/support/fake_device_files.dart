import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/core/platform/device_files.dart';
import 'package:image/image.dart' as img;

/// The phone outside the app. Chosen files are files of the test itself.
class FakeDeviceFiles implements DeviceFiles {
  List<PickedFile> picked = <PickedFile>[];
  final List<(String, List<String>, String)> given =
      <(String, List<String>, String)>[];
  DeviceFilesProblem? problem;
  List<int>? cameraPhoto;

  void _fail() {
    if (problem != null) throw DeviceFilesException(problem!);
  }

  @override
  Future<List<PickedFile>> pickImages({int max = 100}) async => picked;
  @override
  Future<List<PickedFile>> pickFiles() async => picked;

  @override
  Future<int> copyIn(String uri, String path, {required int maxBytes}) async {
    _fail();
    return (await File(uri).copy(path)).length();
  }

  @override
  Future<void> toJpeg(String path, String out, {required int longSide}) async {
    if (!File(path).readAsStringSync().startsWith('HEIC')) {
      throw const DeviceFilesException(DeviceFilesProblem.unreadable);
    }
    File(out).writeAsBytesSync(testJpeg(40, 30));
  }

  @override
  Future<void> encodePixels(
    Uint8List bgra,
    int width,
    int height,
    String out,
  ) async {
    _fail();
    File(out).writeAsBytesSync(
      img.encodeJpg(
        img.Image.fromBytes(
          width: width,
          height: height,
          bytes: bgra.buffer,
          numChannels: 4,
          order: img.ChannelOrder.bgra,
        ),
      ),
    );
  }

  @override
  Future<bool> takePhoto(String path) async {
    if (cameraPhoto == null) return false;
    File(path).writeAsBytesSync(cameraPhoto!);
    return true;
  }

  @override
  Future<void> drawSheet(
    List<SheetPicture> pictures,
    String out, {
    required int width,
    required int height,
  }) async {
    given.add((
      'sheet ${<String>[for (final SheetPicture p in pictures) '${p.left},${p.top},${p.width},${p.height}'].join(' ')}',
      <String>[],
      '',
    ));
    File(out).writeAsBytesSync(testJpeg(20, 28));
  }

  @override
  Future<void> joinImages(
    List<String> paths,
    String out, {
    required int width,
    required bool png,
    required int quality,
  }) async {
    _fail();
    given.add(('join $width', paths, out));
    File(out).writeAsBytesSync(<int>[1, 2, 3]);
  }

  @override
  Future<void> share(List<String> paths, {required String mime}) async {
    _fail();
    given.add(('share', paths, mime));
  }

  @override
  Future<void> open(String path, {required String mime}) async =>
      given.add(('open', <String>[path], mime));
  @override
  Future<void> printPdf(String path, {required String title}) async =>
      given.add(('print', <String>[path], title));
  @override
  Future<bool> saveToDownloads(
    List<String> paths, {
    required String mime,
  }) async {
    _fail();
    given.add(('downloads', paths, mime));
    return true;
  }

  @override
  Future<void> addToGallery(List<String> paths, {required String mime}) async {
    _fail();
    given.add(('gallery', paths, mime));
  }
}

/// A real JPEG in one colour.
Uint8List testJpeg(int w, int h, {int r = 200, int g = 200, int b = 200}) =>
    img.encodeJpg(
      img.Image(width: w, height: h)..clear(img.ColorRgb8(r, g, b)),
    );
