import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/platform/device_files.dart';
import '../../home/application/home_providers.dart';
import '../../home/domain/library_types.dart';
import '../../system_states/application/device_files_provider.dart';
import '../domain/document_exporter.dart';
import '../domain/export_estimator.dart';
import '../domain/export_format.dart';
import '../domain/export_job.dart';
import '../domain/export_options.dart';
import '../domain/export_service.dart';
import 'export_options_provider.dart';

/// Dependency provider for the swappable [ExportService].
final Provider<ExportService> exportServiceProvider = Provider<ExportService>(
  (_) => const MockExportService(),
);

/// Real [DocumentExporter], overridden only in `productionOverrides`.
final Provider<DocumentExporter?> productionDocumentExporterProvider =
    Provider<DocumentExporter?>((Ref ref) => null);

/// Makes real files, or `null` in demo mode.
final Provider<DocumentExporter?> documentExporterProvider =
    Provider<DocumentExporter?>(
      (Ref ref) => ref.watch(libraryUseDemoModeProvider)
          ? null
          : ref.watch(productionDocumentExporterProvider),
    );

/// Optional step-duration override (tests set a tiny duration to avoid slow ticks).
final Provider<Duration?> exportStepDurationProvider = Provider<Duration?>(
  (_) => null,
);

/// Riverpod 3.x Notifier driving simulated page-by-page export progress,
/// cancellation, failure simulation, and completion result creation.
class ExportController extends Notifier<ExportJobState> {
  Timer? _timer;
  CancellationToken? _job;
  String? _forcedFailureReason;
  ExportDestination _lastDestination = ExportDestination.device;

  @override
  ExportJobState build() {
    ref.onDispose(_cancelTimer);
    return const ExportIdle();
  }

  void _cancelTimer() {
    _job?.cancel();
    _job = null;
    _timer?.cancel();
    _timer = null;
  }

  /// Configures a simulated failure reason (used by gallery preview and tests).
  void setForcedFailure(String? reason) {
    _forcedFailureReason = reason;
  }

  /// Freezes state for static gallery screenshots without creating timers.
  void freezeState(ExportJobState frozen) {
    _cancelTimer();
    state = frozen;
  }

  /// Starts a simulated per-page export for the current [exportOptionsProvider] draft.
  void startExport({
    required ExportDestination destination,
    String? forcedFailureReason,
  }) {
    _cancelTimer();
    if (forcedFailureReason != null) {
      _forcedFailureReason = forcedFailureReason;
    }
    _lastDestination = destination;
    if (ref.read(documentExporterProvider) != null) {
      unawaited(_export(destination));
      return;
    }
    final ExportDraftState draft = ref.read(exportOptionsProvider);
    final int totalPages = draft.document.pageCount < 1
        ? 1
        : draft.document.pageCount;

    final Duration? overrideStep = ref.read(exportStepDurationProvider);
    final int totalMs = (totalPages * 200).clamp(800, 6000);
    final Duration tickDuration =
        overrideStep ??
        Duration(milliseconds: (totalMs / totalPages).round().clamp(40, 500));

    int step = 1;
    state = ExportRunning(
      progress: 1 / totalPages,
      currentPage: 1,
      totalPages: totalPages,
      format: draft.options.format,
    );

    _timer = Timer.periodic(tickDuration, (Timer timer) {
      if (step >= totalPages) {
        timer.cancel();
        _timer = null;
        if (_forcedFailureReason != null) {
          state = ExportFailed(_forcedFailureReason!);
          return;
        }
        final ExportService service = ref.read(exportServiceProvider);
        final ExportResult result = service.buildSuccessResult(
          pageCount: totalPages,
          options: draft.options,
          destination: destination,
        );
        state = ExportSuccess(result);
        return;
      }
      step++;
      state = ExportRunning(
        progress: step / totalPages,
        currentPage: step,
        totalPages: totalPages,
        format: draft.options.format,
      );
    });
  }

  Future<void> _export(ExportDestination destination) async {
    final CancellationToken job = _job = CancellationToken();
    final ExportDraftState draft = ref.read(exportOptionsProvider);
    void show(ExportJobState next) {
      if (ref.mounted && identical(_job, job)) state = next;
    }

    void running(int done, int all) => show(
      ExportRunning(
        progress: done / all,
        currentPage: (done + 1).clamp(1, all),
        totalPages: all,
        format: draft.options.format,
      ),
    );

    running(0, draft.document.pageCount < 1 ? 1 : draft.document.pageCount);
    try {
      final ExportedFiles files = await ref
          .read(documentExporterProvider)!
          .make(
            ExportRequest(
              documentIds: draft.document.ids,
              title: draft.document.title,
              options: draft.options,
            ),
            onProgress: running,
            cancel: job,
          );
      if (job.isCancelled || !ref.mounted) return;
      final DeviceFiles device = ref.read(deviceFilesProvider)!;
      if (destination == ExportDestination.device) {
        if (!await device.saveToDownloads(files.paths, mime: files.mime)) {
          show(const ExportFailed('No folder was chosen'));
          return;
        }
      } else {
        await device.share(files.paths, mime: files.mime);
      }
      show(
        ExportSuccess(_resultOf(files, draft.options.format, destination)),
      );
    } on ExportNotPossible catch (e) {
      show(ExportFailed(e.message));
    } on DeviceFilesException catch (e) {
      show(ExportFailed(deviceFilesMessage(e.problem)));
    } on AppException catch (e) {
      if (e.failure is CancelledFailure) return;
      final FailureMessage m = userMessage(e.failure);
      show(ExportFailed('${m.title}. ${m.body}'));
    }
  }

  /// Makes a PDF with the saved settings and hands it to the phone's printing.
  /// Returns what went wrong, or `null`.
  Future<String?> printDocument(String id, String title) => _quick(
    id,
    title,
    ExportFormat.pdf,
    (DeviceFiles d, ExportedFiles f) => d.printPdf(f.paths.single, title: title),
  );

  /// Copies every page to the phone's gallery in full quality.
  Future<String?> addToGallery(String id, String title) => _quick(
    id,
    title,
    ExportFormat.jpg,
    (DeviceFiles d, ExportedFiles f) => d.addToGallery(f.paths, mime: f.mime),
  );

  /// Stores a cut out signature in Downloads. Its picture has a see-through
  /// background, so it is always a PNG.
  Future<ExportResult> saveSignature(Uint8List png) async {
    final ExportedFiles files = await ref
        .read(documentExporterProvider)!
        .picture(png, 'Signature');
    try {
      final bool isSaved = await ref
          .read(deviceFilesProvider)!
          .saveToDownloads(files.paths, mime: files.mime);
      return _resultOf(
        files,
        ExportFormat.png,
        isSaved ? ExportDestination.device : ExportDestination.share,
      );
    } on DeviceFilesException {
      // It can still be opened and shared from the result.
      return _resultOf(files, ExportFormat.png, ExportDestination.share);
    }
  }

  static ExportResult _resultOf(
    ExportedFiles files,
    ExportFormat format,
    ExportDestination destination,
  ) {
    final int count = files.paths.length;
    return ExportResult(
      fileName: count == 1
          ? files.paths.single.split(RegExp(r'[/\\]')).last
          : '$count files',
      sizeLabel: formatEstimatedSize(files.bytes / 1048576),
      pageCount: files.pageCount,
      format: format,
      destination: destination,
      locationLabel: destination == ExportDestination.device
          ? 'Downloads / Doc Scanner'
          : 'Shared copy',
      files: files,
    );
  }

  Future<String?> _quick(
    String id,
    String title,
    ExportFormat format,
    Future<void> Function(DeviceFiles device, ExportedFiles files) use,
  ) async {
    final DocumentExporter? exporter = ref.read(documentExporterProvider);
    final DeviceFiles? device = ref.read(deviceFilesProvider);
    if (exporter == null || device == null) return null;
    try {
      final ExportOptions options = ref
          .read(exportOptionsProvider.notifier)
          .defaultsFor(format, title);
      await use(
        device,
        await exporter.make(
          ExportRequest(
            documentIds: <String>[id],
            title: title,
            options: options,
          ),
        ),
      );
      return null;
    } on ExportNotPossible catch (e) {
      return e.message;
    } on DeviceFilesException catch (e) {
      return deviceFilesMessage(e.problem);
    } on AppException catch (e) {
      final FailureMessage m = userMessage(e.failure);
      return '${m.title}. ${m.body}';
    }
  }

  /// Retries the most recent export destination cleanly.
  void retry({bool clearForcedFailure = true}) {
    if (clearForcedFailure) {
      _forcedFailureReason = null;
    }
    startExport(destination: _lastDestination);
  }

  /// Cancels an active export job and clears any partial result.
  void cancel() {
    _cancelTimer();
    state = const ExportCancelled();
  }

  /// Resets the export controller back to idle.
  void reset() {
    _cancelTimer();
    _forcedFailureReason = null;
    state = const ExportIdle();
  }
}

/// Primary provider controlling active simulated export jobs.
final NotifierProvider<ExportController, ExportJobState>
exportControllerProvider = NotifierProvider<ExportController, ExportJobState>(
  ExportController.new,
);
