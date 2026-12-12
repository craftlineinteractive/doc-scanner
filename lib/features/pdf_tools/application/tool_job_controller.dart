import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/tool_job.dart';

/// Base duration for a simulated PDF tool job; tests override to near zero.
final Provider<Duration> toolJobDurationProvider = Provider<Duration>(
  (Ref ref) => const Duration(milliseconds: 2000),
);

/// Debug/gallery override to simulate a storage failure.
final Provider<bool> toolJobForceFailureProvider = Provider<bool>(
  (Ref ref) => false,
);

class ToolJobController extends Notifier<ToolJobState> {
  Timer? _timer;
  String? _lastLabel;
  ToolResult? _lastResult;
  int _lastPageCount = 6;

  @override
  ToolJobState build() {
    ref.onDispose(() => _timer?.cancel());
    return const ToolJobIdle();
  }

  void start({
    required String label,
    required ToolResult result,
    int pageCount = 6,
  }) {
    _timer?.cancel();
    _lastLabel = label;
    _lastResult = result;
    _lastPageCount = math.max(1, pageCount);

    final Duration baseDuration = ref.read(toolJobDurationProvider);
    final int scaledMs = math.max(
      baseDuration.inMilliseconds <= 50
          ? baseDuration.inMilliseconds
          : 800,
      (baseDuration.inMilliseconds * (_lastPageCount / 6.0)).round().clamp(
        1,
        3500,
      ),
    );
    const int steps = 10;
    final Duration stepDuration = Duration(
      milliseconds: math.max(1, scaledMs ~/ steps),
    );
    final bool forceFail = ref.read(toolJobForceFailureProvider);

    state = ToolJobRunning(progress: 0.08, label: label);

    int tick = 0;
    _timer = Timer.periodic(stepDuration, (Timer t) {
      tick++;
      if (forceFail && tick >= 5) {
        t.cancel();
        state = const ToolJobFailed(reason: 'Not enough storage space');
        return;
      }
      if (tick >= steps) {
        t.cancel();
        state = ToolJobSuccess(result: result);
        return;
      }
      state = ToolJobRunning(progress: tick / steps, label: label);
    });
  }

  void cancel() {
    _timer?.cancel();
    state = const ToolJobCancelled();
  }

  void retry() {
    final String? label = _lastLabel;
    final ToolResult? result = _lastResult;
    if (label == null || result == null) return;
    start(label: label, result: result, pageCount: _lastPageCount);
  }

  void reset() {
    _timer?.cancel();
    state = const ToolJobIdle();
  }
}

final NotifierProvider<ToolJobController, ToolJobState>
toolJobControllerProvider =
    NotifierProvider<ToolJobController, ToolJobState>(ToolJobController.new);
