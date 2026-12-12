import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Debug/profile-only frame timing logger that summarizes every 120 frames.
class FrameTimingLogger {
  FrameTimingLogger._();

  static final FrameTimingLogger instance = FrameTimingLogger._();

  bool _attached = false;
  int _frameCount = 0;
  int _over16Ms = 0;
  int _over32Ms = 0;
  int _worstBuildMs = 0;
  int _worstRasterMs = 0;

  void setEnabled(bool enabled) {
    if (!kDebugMode && !kProfileMode) return;
    if (enabled && !_attached) {
      _resetWindow();
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
      _attached = true;
      debugPrint('[FrameTiming] Logger enabled');
    } else if (!enabled && _attached) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _attached = false;
      debugPrint('[FrameTiming] Logger disabled');
    }
  }

  void _resetWindow() {
    _frameCount = 0;
    _over16Ms = 0;
    _over32Ms = 0;
    _worstBuildMs = 0;
    _worstRasterMs = 0;
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final FrameTiming timing in timings) {
      final int buildMs = timing.buildDuration.inMilliseconds;
      final int rasterMs = timing.rasterDuration.inMilliseconds;
      final int worstMs = math.max(buildMs, rasterMs);

      _frameCount++;
      if (worstMs > 16) _over16Ms++;
      if (worstMs > 32) _over32Ms++;
      if (buildMs > _worstBuildMs) _worstBuildMs = buildMs;
      if (rasterMs > _worstRasterMs) _worstRasterMs = rasterMs;

      if (_frameCount >= 120) {
        final int worstTotal = math.max(_worstBuildMs, _worstRasterMs);
        debugPrint(
          '[FrameTiming] 120 frames: >16ms=$_over16Ms, >32ms=$_over32Ms, '
          'worst=${worstTotal}ms (build=${_worstBuildMs}ms, raster=${_worstRasterMs}ms)',
        );
        _resetWindow();
      }
    }
  }
}

/// Controls whether [FrameTimingLogger] is active in debug/profile builds.
class FrameTimingEnabledNotifier extends Notifier<bool> {
  static const bool _envEnabled = bool.fromEnvironment('FRAME_TIMING');

  @override
  bool build() {
    if (_envEnabled && (kDebugMode || kProfileMode)) {
      FrameTimingLogger.instance.setEnabled(true);
      return true;
    }
    return false;
  }

  void toggle(bool value) {
    if (!kDebugMode && !kProfileMode) return;
    state = value;
    FrameTimingLogger.instance.setEnabled(value);
  }
}

final NotifierProvider<FrameTimingEnabledNotifier, bool>
frameTimingEnabledProvider =
    NotifierProvider<FrameTimingEnabledNotifier, bool>(
      FrameTimingEnabledNotifier.new,
    );
