import 'image_header.dart';
import 'scan_request.dart';

/// Handle to one piece of engine work.
abstract interface class ScanTask<T> {
  /// Completes with the result, or with a `ScanException`.
  Future<T> get result;

  /// Stops the work. [result] then fails with `ScanFailure.cancelled`.
  void cancel();
}

/// Image work for scanned pages. Everything runs off the UI thread.
///
/// Later steps add straightening, adjustment and filters here.
abstract interface class ScanEngine {
  /// Reads type, size and orientation without decoding.
  Future<ImageHeader> inspect(ImageSource source);

  /// Loads an image safely at the requested size.
  ScanTask<EngineImage> load(LoadRequest request);

  /// Finds the four corners of the page.
  ScanTask<EdgeFinding> findEdges(EdgeRequest request);

  Future<void> dispose();
}
