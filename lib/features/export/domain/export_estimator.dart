import 'export_format.dart';
import 'export_options.dart';

/// Deterministic size estimator for mock export configurations.
double estimateSizeMb(int pageCount, ExportOptions options) {
  final int safePages = pageCount < 1 ? 1 : pageCount;
  double baseMb;

  switch (options.format) {
    case ExportFormat.pdf:
      final double factor = switch (options.quality) {
        ExportQuality.low => 0.09,
        ExportQuality.medium => 0.20,
        ExportQuality.high => 0.28,
      };
      baseMb = safePages * factor;
      if (options.searchablePdf) {
        baseMb *= 1.10;
      }
      break;
    case ExportFormat.jpg:
      final double resFactor = switch (options.imageResolution) {
        ExportResolution.original => 0.45,
        ExportResolution.high => 0.28,
        ExportResolution.medium => 0.14,
      };
      final double qualityScale = 0.4 + 0.6 * (options.imageQuality.clamp(10, 100) / 100.0);
      baseMb = safePages * resFactor * qualityScale;
      break;
    case ExportFormat.png:
      final double resFactor = switch (options.imageResolution) {
        ExportResolution.original => 0.85,
        ExportResolution.high => 0.52,
        ExportResolution.medium => 0.25,
      };
      baseMb = safePages * resFactor;
      break;
    case ExportFormat.word:
      baseMb = safePages * 0.05;
      break;
    case ExportFormat.txt:
      baseMb = safePages * 0.003;
      break;
  }

  return baseMb;
}

/// Formats a size in megabytes into a human-readable `"X.Y MB"` or `"N KB"` label.
String formatEstimatedSize(double sizeMb) {
  if (sizeMb < 1.0) {
    final int kb = (sizeMb * 1024).round();
    return '${kb < 1 ? 1 : kb} KB';
  }
  return '${sizeMb.toStringAsFixed(1)} MB';
}
