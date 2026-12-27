import 'dart:math' as math;

import 'image_header.dart';
import 'scan_failure.dart';

/// Largest memory one load may need, on top of the idle app.
const int kScanPeakBudgetBytes = 200 * 1024 * 1024;

/// Largest side and pixel count that are taken seriously at all.
const int kScanMaxSide = 30000;
const int kScanMaxPixels = 250 * 1000 * 1000;
const int kScanMaxFileBytes = 64 * 1024 * 1024;

/// How to decode an image so that it never needs more than the budget.
class DecodePlan {
  const DecodePlan._({
    required this.reduction,
    required this.outWidth,
    required this.outHeight,
    required this.peakBytes,
  });

  /// Chooses the strongest reduction that still covers [longSide], or a stronger
  /// one when memory would not be enough.
  ///
  /// Only JPEG can be decoded smaller; other types need their full bitmap.
  factory DecodePlan.of(
    ImageHeader header,
    int longSide, {
    int budgetBytes = kScanPeakBudgetBytes,
  }) {
    final ScanFailure? problem = headerProblem(header);
    if (problem != null) throw ScanException(problem);

    int reduction = 1;
    if (header.format == ScanImageFormat.jpeg) {
      while (reduction < 8 && header.longSide ~/ (reduction * 2) >= longSide) {
        reduction *= 2;
      }
    }
    final int bytesPerPixel = header.format == ScanImageFormat.jpeg
        ? 3
        : math.max(3, header.channels) * (header.bitDepth > 8 ? 2 : 1);

    while (true) {
      final int decodedWidth = (header.width / reduction).ceil();
      final int decodedHeight = (header.height / reduction).ceil();
      final double scale = math.min(
        1 / reduction,
        longSide / header.longSide,
      );
      final int width = math.max(1, (header.width * scale).round());
      final int height = math.max(1, (header.height * scale).round());

      final int decoded = decodedWidth * decodedHeight * bytesPerPixel;
      // Two output bitmaps: turning and encoding need a second one.
      final int peak =
          header.byteLength * 2 +
          math.max(
            decoded + header.coefficientBytes,
            decoded + width * height * 3 * 2,
          );
      if (peak <= budgetBytes) {
        return DecodePlan._(
          reduction: reduction,
          outWidth: width,
          outHeight: height,
          peakBytes: peak,
        );
      }
      // A slightly smaller page is better than refusing the photo.
      if (header.format != ScanImageFormat.jpeg || reduction == 8) {
        throw const ScanException(ScanFailure.tooLarge);
      }
      reduction *= 2;
    }
  }

  /// 1, 2, 4 or 8.
  final int reduction;

  /// Output size before the orientation is applied.
  final int outWidth;
  final int outHeight;

  /// Estimated peak memory.
  final int peakBytes;
}

/// Why an image is refused before decoding, or `null` when it is fine.
ScanFailure? headerProblem(ImageHeader h) {
  if (h.format == ScanImageFormat.heif) return ScanFailure.needsPlatformDecoder;
  if (h.width <= 0 || h.height <= 0) return ScanFailure.empty;
  if (h.width > kScanMaxSide ||
      h.height > kScanMaxSide ||
      h.width * h.height > kScanMaxPixels ||
      h.byteLength > kScanMaxFileBytes) {
    return ScanFailure.tooLarge;
  }
  if (!h.isComplete) return ScanFailure.damaged;
  if (h.format == ScanImageFormat.jpeg && h.channels == 4) {
    return ScanFailure.unsupportedColour;
  }
  return null;
}
