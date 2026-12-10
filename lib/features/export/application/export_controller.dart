import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/export_job.dart';
import '../domain/export_options.dart';
import '../domain/export_service.dart';
import 'export_options_provider.dart';

/// Dependency provider for the swappable [ExportService].
final Provider<ExportService> exportServiceProvider = Provider<ExportService>(
  (_) => const MockExportService(),
);

/// Optional step-duration override (tests set a tiny duration to avoid slow ticks).
final Provider<Duration?> exportStepDurationProvider = Provider<Duration?>(
  (_) => null,
);

/// Riverpod 3.x Notifier driving simulated page-by-page export progress,
/// cancellation, failure simulation, and completion result creation.
class ExportController extends Notifier<ExportJobState> {
  Timer? _timer;
  String? _forcedFailureReason;
  ExportDestination _lastDestination = ExportDestination.device;

  @override
  ExportJobState build() {
    ref.onDispose(_cancelTimer);
    return const ExportIdle();
  }

  void _cancelTimer() {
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
