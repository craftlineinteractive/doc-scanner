import '../../../core/models/scan_document.dart';
import '../../../core/platform/device_files.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../home/domain/library_types.dart';
import '../../scan_review/domain/scan_filter.dart';
import '../../scan_review/domain/scan_page.dart';
import 'import_rules.dart';

/// Most pages taken from one PDF.
const int kMaxImportPdfPages = 500;

/// How imported pictures become pages.
class ImportSettings {
  const ImportSettings({
    this.autoCrop = true,
    this.filter = ScanFilter.original,
    this.size = FullSizeCap.high,
    this.folderId,
  });

  /// Cut the page out where the engine is sure about it. Other pictures stay
  /// whole and keep their colours.
  final bool autoCrop;

  /// Look of pages that were cut out.
  final ScanFilter filter;
  final FullSizeCap size;
  final String? folderId;
}

/// One file could not be imported; [reason] is for the user.
class ImportNotPossible implements Exception {
  const ImportNotPossible(this.reason);

  final String reason;
}

abstract interface class DocumentImporter {
  /// Makes one document of [item]. Throws an [ImportNotPossible] or an
  /// `AppException`; then nothing of it is left.
  Future<ScanDocument> import(
    AcceptedImport item,
    ImportSettings settings, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  });

  /// Reads [file] in as a photo at [path] and gives a page for a scan that is
  /// open. [path] is complete only when this returns.
  Future<ScanPage> photo(
    PickedFile file,
    String id,
    String path,
    ImportSettings settings,
  );
}
