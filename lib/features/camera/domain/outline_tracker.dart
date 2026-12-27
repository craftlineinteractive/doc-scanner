import 'dart:math' as math;

import '../../../core/scan_engine/domain/edges/geometry.dart';

/// From a fraction of the small frame to a fraction of the preview.
///
/// Both are cut from the middle of the same sensor and may have different
/// shapes. Aspects are width over height, upright; [sensorAspect] is long side
/// over short side.
PagePoint frameToPreview(
  PagePoint p, {
  required double frameAspect,
  required double previewAspect,
  required double sensorAspect,
  bool isMirrored = false,
}) {
  // Part of the sensor's width and height that a picture of this shape uses.
  (double, double) used(double aspect) {
    final double sensor = aspect < 1 ? 1 / sensorAspect : sensorAspect;
    return aspect > sensor ? (1, sensor / aspect) : (aspect / sensor, 1);
  }

  final (double fw, double fh) = used(frameAspect);
  final (double pw, double ph) = used(previewAspect);
  final double x = 0.5 + (p.x - 0.5) * fw / pw;
  final double y = 0.5 + (p.y - 0.5) * fh / ph;
  return (x: isMirrored ? 1 - x : x, y: y);
}

/// What to show after a frame.
class TrackedOutline {
  const TrackedOutline({
    this.corners,
    this.guess,
    this.steady = 0,
    this.isReady = false,
    this.isTaken = false,
  });
  static const TrackedOutline nothing = TrackedOutline();

  /// Smoothed corners, or `null` to show no outline.
  final List<PagePoint>? corners;

  /// Where the page may be, while that is not sure.
  final List<PagePoint>? guess;

  /// How much of the waiting time is over, 0 to 1.
  final double steady;

  /// This page was photographed already; the camera waits for another one.
  final bool isTaken;

  /// Take the photo now. True once per page.
  final bool isReady;
}

/// Turns the outlines of single frames into a calm one and decides when to
/// take the photo by itself.
class OutlineTracker {
  /// A page that moves less than this part of the picture counts as still.
  static const double stillWithin = 0.018;

  /// A jump beyond this is another page, not a moving hand.
  static const double _samePageWithin = 0.15;

  /// How far a page has to move to be taken a second time.
  static const double _movedAway = 0.12;

  /// Without a sure outline for this long, the page counts as gone.
  static const Duration goneAfter = Duration(milliseconds: 700);

  /// A short miss does not make the outline blink.
  static const Duration _hideAfter = Duration(milliseconds: 350);

  /// Frames needed at least, however slow the phone is.
  static const int _leastFrames = 4;

  List<PagePoint>? _shown;
  List<PagePoint>? _guess;
  List<PagePoint>? _anchor;
  List<PagePoint>? _taken;
  Duration _anchorAt = Duration.zero;
  Duration _seenAt = Duration.zero;
  int _frames = 0;

  /// The page now in view was photographed; wait for another one.
  void markTaken() {
    _taken = _shown;
    _restart();
  }

  void reset() {
    _shown = _taken = _guess = null;
    _restart();
  }

  void _restart() {
    _anchor = null;
    _frames = 0;
  }

  /// [corners] of a sure outline, or `null`. [wait] is how long the page has to
  /// lie still; `null` never takes a photo. [guess] is only shown.
  TrackedOutline add(
    List<PagePoint>? corners,
    Duration now,
    Duration? wait, {
    List<PagePoint>? guess,
  }) {
    if (corners == null) {
      if (now - _seenAt >= goneAfter) {
        _taken = null;
        _restart();
      }
      if (now - _seenAt >= _hideAfter) _shown = null;
      final List<PagePoint>? last = _guess;
      _guess = guess == null || last == null
          ? guess
          : _between(last, guess, 0.45);
      return TrackedOutline(
        corners: _shown,
        guess: _shown == null ? _guess : null,
      );
    }
    _guess = null;
    _seenAt = now;
    final List<PagePoint>? before = _shown;
    final double moved = before == null ? 1 : _distance(before, corners);
    if (before == null || moved > _samePageWithin) {
      _shown = corners;
    } else {
      // Calm while still, quick while moving.
      final double follow = (0.3 + moved * 12).clamp(0.3, 0.9);
      _shown = _between(before, corners, follow);
    }
    final List<PagePoint>? taken = _taken;
    if (taken != null) {
      if (_distance(taken, corners) < _movedAway) {
        return TrackedOutline(corners: _shown, isTaken: true);
      }
      _taken = null;
    }
    final List<PagePoint>? anchor = _anchor;
    if (anchor == null || _distance(anchor, corners) > stillWithin) {
      _anchor = corners;
      _anchorAt = now;
      _frames = 1;
      return TrackedOutline(corners: _shown);
    }
    _frames++;
    if (wait == null) return TrackedOutline(corners: _shown);
    final double steady = wait == Duration.zero
        ? 1
        : ((now - _anchorAt).inMicroseconds / wait.inMicroseconds).clamp(0, 1);
    return TrackedOutline(
      corners: _shown,
      steady: steady,
      isReady: steady >= 1 && _frames >= _leastFrames,
    );
  }

  static List<PagePoint> _between(
    List<PagePoint> a,
    List<PagePoint> b,
    double t,
  ) => <PagePoint>[
    for (int i = 0; i < 4; i++)
      (x: a[i].x + (b[i].x - a[i].x) * t, y: a[i].y + (b[i].y - a[i].y) * t),
  ];

  /// Largest move of one corner.
  static double _distance(List<PagePoint> a, List<PagePoint> b) {
    double most = 0;
    for (int i = 0; i < 4; i++) {
      most = math.max(most, distanceBetween(a[i], b[i]));
    }
    return most;
  }
}
