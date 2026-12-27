import 'dart:typed_data';

/// A file the user chose in another app.
class PickedFile {
  const PickedFile({
    required this.uri,
    required this.name,
    this.bytes,
    this.mime,
  });

  /// Address to read it once with [DeviceFiles.copyIn]. Never logged.
  final String uri;
  final String name;

  /// `null` when the other app does not say.
  final int? bytes;
  final String? mime;
}

/// A picture and its place on a sheet, in pixels.
typedef SheetPicture = ({
  String path,
  int left,
  int top,
  int width,
  int height,
});

enum DeviceFilesProblem {
  /// No app on the phone can do this.
  noApp,
  denied,
  tooLarge,
  full,
  unreadable,

  /// This Android version cannot do it.
  unsupported,

  /// Another picker is still open.
  busy,
  failed,
}

class DeviceFilesException implements Exception {
  const DeviceFilesException(this.problem);

  final DeviceFilesProblem problem;

  @override
  String toString() => 'DeviceFilesException(${problem.name})';
}

/// Files outside the app's private folder: choosing, reading in, and giving
/// away. Every call can throw a [DeviceFilesException].
abstract interface class DeviceFiles {
  /// The phone's photo picker. Empty when the user went back.
  Future<List<PickedFile>> pickImages({int max = 100});

  /// PDFs and images from any app. Empty when the user went back.
  Future<List<PickedFile>> pickFiles();

  /// Copies the content of [uri] to [path] and returns its size.
  Future<int> copyIn(String uri, String path, {required int maxBytes});

  /// Turns a picture only the phone can read, such as HEIC, into a JPEG.
  Future<void> toJpeg(String path, String out, {required int longSide});

  /// Writes a drawn page, four bytes per pixel with blue first, as a JPEG.
  Future<void> encodePixels(Uint8List bgra, int width, int height, String out);

  /// Draws [pictures] on a white sheet of [width] by [height] pixels.
  Future<void> drawSheet(
    List<SheetPicture> pictures,
    String out, {
    required int width,
    required int height,
  });

  /// Lets the phone's camera app take a photo; `false` when the user went back.
  Future<bool> takePhoto(String path);

  /// Puts pictures below each other into one, at most [width] wide.
  Future<void> joinImages(
    List<String> paths,
    String out, {
    required int width,
    required bool png,
    required int quality,
  });

  Future<void> share(List<String> paths, {required String mime});
  Future<void> open(String path, {required String mime});
  Future<void> printPdf(String path, {required String title});

  /// Copies files to Downloads; `false` when the user went back.
  Future<bool> saveToDownloads(List<String> paths, {required String mime});
  Future<void> addToGallery(List<String> paths, {required String mime});
}
