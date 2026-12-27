import 'dart:typed_data';

import 'image_header.dart';

/// Where the pixels come from. Files are read inside the worker.
sealed class ImageSource {
  const ImageSource();
  const factory ImageSource.file(String path) = FileImageSource;
  const factory ImageSource.bytes(Uint8List bytes) = BytesImageSource;
}

final class FileImageSource extends ImageSource {
  const FileImageSource(this.path);

  /// Absolute path. Never logged.
  final String path;
}

final class BytesImageSource extends ImageSource {
  const BytesImageSource(this.bytes);
  final Uint8List bytes;
}

/// Longest side of the full-size output for each scan quality setting.
enum FullSizeCap {
  /// A4 at about 200 dpi.
  standard(2400),

  /// A4 at 300 dpi.
  high(3508),

  /// A4 at about 420 dpi.
  max(5000);

  const FullSizeCap(this.longSide);
  final int longSide;
}

/// The size an image is wanted in. Images are never enlarged.
class ScanTarget {
  const ScanTarget(this.longSide, {this.quality = 90});

  /// Small copy for finding page corners.
  static const ScanTarget detection = ScanTarget(512, quality: 95);

  /// Copy shown on screen.
  static const ScanTarget preview = ScanTarget(1600, quality: 88);

  /// Thumbnail on library cards.
  static const ScanTarget thumbnail = ScanTarget(320, quality: 82);

  factory ScanTarget.full(FullSizeCap cap) =>
      ScanTarget(cap.longSide, quality: 92);

  final int longSide;

  /// JPEG quality of the result, 1 to 100.
  final int quality;
}

/// Order in which waiting work runs.
enum ScanPriority { visible, normal, background }

/// Loads an image upright, in sRGB, on white, at a given size.
class LoadRequest {
  const LoadRequest({
    required this.source,
    required this.target,
    this.priority = ScanPriority.normal,
    this.replaceKey,
    this.timeout = const Duration(seconds: 20),
  });

  final ImageSource source;
  final ScanTarget target;
  final ScanPriority priority;

  /// A newer request with the same key cancels the older one, so a slider
  /// only ever waits for its latest value.
  final String? replaceKey;
  final Duration timeout;
}

/// Time spent in one stage.
class StageTiming {
  const StageTiming(this.stage, this.micros);
  final String stage;
  final int micros;
}

/// A finished image: JPEG bytes without any metadata.
class EngineImage {
  const EngineImage({
    required this.jpeg,
    required this.width,
    required this.height,
    required this.sourceFormat,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.timings,
  });

  final Uint8List jpeg;
  final int width;
  final int height;
  final ScanImageFormat sourceFormat;

  /// Upright size of the source.
  final int sourceWidth;
  final int sourceHeight;
  final List<StageTiming> timings;
}
