import 'document_exporter.dart';
import 'export_format.dart';
import 'export_options.dart';

/// Metadata returned upon a completed simulated export job.
class ExportResult {
  const ExportResult({
    required this.fileName,
    required this.sizeLabel,
    required this.pageCount,
    required this.format,
    required this.destination,
    this.locationLabel = 'Downloads / Doc Scanner',
    this.files,
  });

  /// The real files, or `null` for a sample.
  final ExportedFiles? files;

  final String fileName;
  final String sizeLabel;
  final int pageCount;
  final ExportFormat format;
  final ExportDestination destination;
  final String locationLabel;
}

/// Sealed state machine representing the lifecycle of an export operation.
sealed class ExportJobState {
  const ExportJobState();
}

class ExportIdle extends ExportJobState {
  const ExportIdle();
}

class ExportRunning extends ExportJobState {
  const ExportRunning({
    required this.progress,
    required this.currentPage,
    required this.totalPages,
    required this.format,
  });

  final double progress;
  final int currentPage;
  final int totalPages;
  final ExportFormat format;
}

class ExportSuccess extends ExportJobState {
  const ExportSuccess(this.result);

  final ExportResult result;
}

class ExportFailed extends ExportJobState {
  const ExportFailed(this.reason);

  final String reason;
}

class ExportCancelled extends ExportJobState {
  const ExportCancelled();
}
