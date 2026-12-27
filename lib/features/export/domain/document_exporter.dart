import 'dart:typed_data';

import '../../home/domain/library_types.dart';
import 'export_options.dart';

/// What to export: every page of [documentIds], in this order.
class ExportRequest {
  const ExportRequest({
    required this.documentIds,
    required this.title,
    required this.options,
  });

  final List<String> documentIds;
  final String title;
  final ExportOptions options;
}

/// Finished files in a private folder, ready to be given away.
class ExportedFiles {
  const ExportedFiles({
    required this.paths,
    required this.mime,
    required this.bytes,
    required this.pageCount,
  });

  /// Never logged.
  final List<String> paths;
  final String mime;
  final int bytes;
  final int pageCount;
}

/// The export cannot be done; [message] is for the user.
class ExportNotPossible implements Exception {
  const ExportNotPossible(this.message);

  final String message;
}

abstract interface class DocumentExporter {
  /// Throws an [ExportNotPossible] or an `AppException`; then no file is left.
  Future<ExportedFiles> make(
    ExportRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  });

  /// A finished PNG as a file to give away.
  Future<ExportedFiles> picture(Uint8List png, String name);

  /// Removes files of earlier exports that nobody needs any more.
  Future<void> clearOld({Duration olderThan});
}
