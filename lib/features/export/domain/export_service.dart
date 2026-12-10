import 'export_estimator.dart';
import 'export_job.dart';
import 'export_options.dart';

/// Abstract contract for export generation (swappable in logic phase).
abstract class ExportService {
  ExportResult buildSuccessResult({
    required int pageCount,
    required ExportOptions options,
    required ExportDestination destination,
  });
}

/// Simulated in-memory implementation computing deterministic metadata.
class MockExportService implements ExportService {
  const MockExportService();

  @override
  ExportResult buildSuccessResult({
    required int pageCount,
    required ExportOptions options,
    required ExportDestination destination,
  }) {
    final String baseName = options.fileName.trim();
    final String fullFileName = baseName.endsWith(options.format.dotExtension)
        ? baseName
        : '$baseName${options.format.dotExtension}';
    final double mb = estimateSizeMb(pageCount, options);

    return ExportResult(
      fileName: fullFileName,
      sizeLabel: formatEstimatedSize(mb),
      pageCount: pageCount,
      format: options.format,
      destination: destination,
    );
  }
}
