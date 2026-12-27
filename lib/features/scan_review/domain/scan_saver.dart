import '../../../core/models/scan_document.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../home/domain/library_types.dart';
import 'scan_page.dart';

/// Everything needed to turn pages into one document.
class SaveRequest {
  const SaveRequest({
    required this.id,
    required this.name,
    required this.pages,
    this.folderId,
    this.size = FullSizeCap.high,
  });

  /// Id of the new document. It is chosen before anything is written, so that
  /// an interrupted save can be recognised.
  final String id;

  /// Wanted name; it gets a number when the folder has it already.
  final String name;
  final List<ScanPage> pages;
  final String? folderId;
  final FullSizeCap size;
}

/// A page could not be made, so nothing was saved.
class PageNotSaved implements Exception {
  const PageNotSaved(this.number, this.failure);

  /// Counted from 1.
  final int number;
  final ScanFailure failure;

  String get message =>
      'Page $number could not be made. Retake or delete it, then save again.';
}

/// Writes documents to the library: all pages, small pictures and rows, or
/// nothing at all.
abstract interface class ScanSaver {
  /// Throws a [PageNotSaved] or an `AppException`; then nothing is left behind.
  Future<ScanDocument> save(
    SaveRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  });

  /// Settles a save that was cut off: `true` when document [id] was complete,
  /// otherwise its leftover files are removed.
  Future<bool> settle(String id);
}
