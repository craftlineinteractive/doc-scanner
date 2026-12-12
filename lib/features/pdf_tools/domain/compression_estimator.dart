import 'dart:math' as math;
import 'tool_limits.dart';

enum CompressionLevel { light, recommended, maximum }

extension CompressionLevelMeta on CompressionLevel {
  String get label {
    switch (this) {
      case CompressionLevel.light:
        return 'Light';
      case CompressionLevel.recommended:
        return 'Recommended';
      case CompressionLevel.maximum:
        return 'Maximum';
    }
  }

  String get description {
    switch (this) {
      case CompressionLevel.light:
        return 'Best quality, smaller file';
      case CompressionLevel.recommended:
        return 'Balanced size and quality';
      case CompressionLevel.maximum:
        return 'Smallest file, lower image quality';
    }
  }

  double get factor {
    switch (this) {
      case CompressionLevel.light:
        return 0.80;
      case CompressionLevel.recommended:
        return 0.55;
      case CompressionLevel.maximum:
        return 0.35;
    }
  }
}

double estimateCompressed(double originalMb, CompressionLevel level) {
  if (originalMb <= 0) return 0.0;
  return math.min(originalMb, originalMb * level.factor);
}

int compressionSavingsPercent(double originalMb, double estimatedMb) {
  if (originalMb <= 0) return 0;
  final double ratio = 1.0 - (estimatedMb / originalMb);
  return (ratio * 100).round().clamp(0, 100);
}

bool needsCompressionWarning(CompressionLevel level) =>
    level == CompressionLevel.maximum;

bool isAlreadyOptimized(double originalMb, double estimatedMb) =>
    compressionSavingsPercent(originalMb, estimatedMb) <
    PdfToolLimits.minCompressSavingPercent;

String formatPdfSizeMb(double mb) {
  if (mb < 1.0) {
    return '${(mb * 1024).round()} KB';
  }
  return '${mb.toStringAsFixed(1)} MB';
}
