import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../domain/page_photo.dart';
import '../domain/scan_page.dart';
import 'page_photo_provider.dart';

/// Makes pages in full quality from their untouched photos, one after the
/// other, so that only one large picture is in memory.
class PageRenderer {
  PageRenderer(this._engine);

  final ScanEngine _engine;
  ScanTask<Object?>? _running;
  bool _cancelled = false;

  /// Stops after the current step. Pages already handed over stay valid.
  void cancel() {
    _cancelled = true;
    _running?.cancel();
  }

  /// Hands every finished page to [onPage], which should store it at once, and
  /// tells [onProgress] how many are through. Returns the pages that could not
  /// be made, with the reason; the others are not affected by them.
  ///
  /// Throws a `ScanException` with `cancelled` after [cancel].
  Future<Map<String, ScanFailure>> run(
    List<ScanPage> pages,
    FullSizeCap size, {
    required Future<void> Function(ScanPage page, FlatPage result) onPage,
    void Function(int done, int all)? onProgress,
  }) async {
    final Map<String, ScanFailure> failed = <String, ScanFailure>{};
    final List<ScanPage> real = pages
        .where((ScanPage p) => p.photo != null)
        .toList();
    for (int i = 0; i < real.length; i++) {
      final ScanPage page = real[i];
      final PagePhoto photo = page.photo!;
      try {
        final List<PagePoint> corners =
            photo.corners ??
            (await _step(
              _engine.findEdges(
                EdgeRequest(source: ImageSource.file(photo.path)),
              ),
            )).edges.corners;
        final FlatPage result = await _step(
          _engine.flatten(
            flattenRequestFor(
              page,
              photo,
              corners,
              target: ScanTarget.full(size),
              look: page.look,
              priority: ScanPriority.normal,
            ),
          ),
        );
        // What was found belongs to the page, or it could not be made again.
        await onPage(
          page.copyWith(photo: photo.withFound(corners, result.degrees)),
          result,
        );
      } on ScanException catch (e) {
        if (e.failure == ScanFailure.cancelled) rethrow;
        failed[page.id] = e.failure;
      }
      onProgress?.call(i + 1, real.length);
    }
    return failed;
  }

  Future<T> _step<T>(ScanTask<T> task) async {
    if (_cancelled) {
      task.result.ignore();
      task.cancel();
      throw const ScanException(ScanFailure.cancelled);
    }
    _running = task;
    return task.result;
  }
}
