import '../../../core/errors/app_failure.dart';
import '../../../core/models/page_edits.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../tags/domain/tag_rules.dart';
import 'library_undo.dart';

/// Cooperative cancellation handle checked between multi-file operations.
class CancellationToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }

  /// Throws `AppException(AppFailure.cancelled())` if already cancelled.
  void throwIfCancelled() {
    if (_cancelled) {
      throw const AppException(AppFailure.cancelled());
    }
  }
}

/// Pure page metadata payload supplied when creating a persisted document from
/// already-written vault page files.
class LibraryPageInput {
  const LibraryPageInput({
    required this.originalRelPath,
    this.processedRelPath,
    this.thumbRelPath,
    this.widthPx = 0,
    this.heightPx = 0,
    this.sizeBytes = 0,
    this.rotationQuarterTurns = 0,
    this.filterKey = 'original',
    this.edits = PageEdits.none,
  });

  final String originalRelPath;
  final String? processedRelPath;
  final String? thumbRelPath;
  final int widthPx;
  final int heightPx;
  final int sizeBytes;
  final int rotationQuarterTurns;
  final String filterKey;
  final PageEdits edits;
}

/// Stored page metadata returned from [LibraryRepository.listPages].
class LibraryPageRecord {
  const LibraryPageRecord({
    required this.id,
    required this.documentId,
    required this.pageIndex,
    required this.originalRelPath,
    this.processedRelPath,
    this.thumbRelPath,
    required this.widthPx,
    required this.heightPx,
    required this.sizeBytes,
    required this.rotationQuarterTurns,
    required this.filterKey,
    this.edits = PageEdits.none,
    required this.createdAtMs,
  });

  final String id;
  final String documentId;
  final int pageIndex;
  final String originalRelPath;
  final String? processedRelPath;
  final String? thumbRelPath;
  final int widthPx;
  final int heightPx;
  final int sizeBytes;
  final int rotationQuarterTurns;
  final String filterKey;
  final PageEdits edits;
  final int createdAtMs;
}

/// Result of moving documents across folders or root (`null`).
class LibraryMoveResult {
  const LibraryMoveResult({
    required this.movedIds,
    required this.skippedClashIds,
  });

  final List<String> movedIds;
  final List<String> skippedClashIds;
}

/// Typed outcome for folder restoration inside Trash / Undo.
class LibraryRestoreResult {
  const LibraryRestoreResult({
    required this.restoredIds,
    this.restoredToRootIds = const <String>[],
    this.conflictMessage,
  });

  final List<String> restoredIds;
  final List<String> restoredToRootIds;
  final String? conflictMessage;

  bool get hasConflict => conflictMessage != null;
}

/// Optional UI hook for applying tri-state tags through [LibraryRepository].
typedef LibraryTagSelection = Map<String, TriChoice>;

/// Snapshot tuple exposed synchronously when supported (in-memory demo path).
typedef LibrarySyncSnapshot = ({
  List<ScanFolder> folders,
  List<ScanDocument> documents,
  LibraryUndoAction? lastUndo,
  int nextId,
});
