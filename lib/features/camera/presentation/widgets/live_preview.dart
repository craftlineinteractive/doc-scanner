import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/live_camera_provider.dart';
import '../../domain/outline_tracker.dart';
import '../../domain/scan_camera.dart';

/// The camera's own picture, filling the space without being stretched, with the outline of the page.
/// Tap to focus, pinch to zoom.
class LivePreview extends ConsumerStatefulWidget {
  const LivePreview({
    super.key,
    this.overlay,
    this.hasDots = false,
    this.hasIdleDots = false,
  });

  /// Drawn over what is shown of the picture, such as the grid.
  final Widget? overlay;

  /// A dot on every corner of the page.
  final bool hasDots;

  /// The dots are there before a page is.
  final bool hasIdleDots;

  @override
  ConsumerState<LivePreview> createState() => _LivePreviewState();
}

class _LivePreviewState extends ConsumerState<LivePreview> {
  double _zoomAtStart = 1;

  @override
  Widget build(BuildContext context) {
    final CameraLayout? layout = ref.watch(
      liveCameraProvider.select((LiveCameraState s) => s.layout),
    );
    if (layout == null) return const SizedBox.expand();
    final LiveCameraNotifier camera = ref.read(liveCameraProvider.notifier);
    Widget picture = RotatedBox(
      quarterTurns: layout.quarterTurns,
      child: Texture(textureId: layout.texture),
    );
    if (layout.isMirrored) {
      picture = Transform.scale(scaleX: -1, child: picture);
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final Size area = box.biggest;
        final Size size = previewSize(area, layout.aspect);
        camera.setVisible(
          math.min(1, area.width / size.width),
          math.min(1, area.height / size.height),
        );
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              OverflowBox(
                minWidth: size.width,
                maxWidth: size.width,
                minHeight: size.height,
                maxHeight: size.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (TapUpDetails d) => camera.focusAt((
                    x: (d.localPosition.dx / size.width).clamp(0.0, 1.0),
                    y: (d.localPosition.dy / size.height).clamp(0.0, 1.0),
                  )),
                  onScaleStart: (_) =>
                      _zoomAtStart = ref.read(liveCameraProvider).zoom,
                  onScaleUpdate: (ScaleUpdateDetails d) {
                    if (d.pointerCount > 1) {
                      camera.setZoom(_zoomAtStart * d.scale);
                    }
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      picture,
                      _Outline(
                        hasDots: widget.hasDots,
                        idle: widget.hasIdleDots
                            ? _idleCorners(area, size)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.overlay != null) IgnorePointer(child: widget.overlay),
            ],
          ),
        );
      },
    );
  }

  /// Where the dots wait for a page: a sheet in the middle of what is shown.
  static List<PagePoint> _idleCorners(Size area, Size size) {
    final double w = math.min(area.width, size.width) * 0.72;
    final double h = math.min(
      math.min(area.height, size.height) * 0.76,
      w * 1.41,
    );
    final double x = w / size.width / 2, y = h / size.height / 2;
    return <PagePoint>[
      (x: 0.5 - x, y: 0.5 - y),
      (x: 0.5 + x, y: 0.5 - y),
      (x: 0.5 + x, y: 0.5 + y),
      (x: 0.5 - x, y: 0.5 + y),
    ];
  }
}

/// Most that the picture grows past its own shape to fill the screen.
const double _mostGrowth = 1.35;

/// Size of a picture with [aspect] that fills [area] without being stretched.
/// Its rim is cut off, but never more than about a quarter of it.
Size previewSize(Size area, double aspect) {
  final double whole = math.min(area.width, area.height * aspect);
  final double filling = math.max(area.width, area.height * aspect);
  final double width = math.min(filling, whole * _mostGrowth);
  return Size(width, width / aspect);
}

/// Only this part is drawn again with every frame.
class _Outline extends ConsumerWidget {
  const _Outline({required this.hasDots, this.idle});

  final bool hasDots;

  /// Corners to show while there is no page.
  final List<PagePoint>? idle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (TrackedOutline outline, PagePoint? focus) = ref.watch(
      liveCameraProvider.select(
        (LiveCameraState s) => (s.outline, s.focusPoint),
      ),
    );
    final List<PagePoint>? page = outline.corners;
    final List<PagePoint>? target = !hasDots
        ? page
        : page ?? outline.guess ?? idle;
    final bool isStill = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return IgnorePointer(
      child: RepaintBoundary(
        child: target == null
            ? CustomPaint(painter: OutlinePainter(null, focus))
            : TweenAnimationBuilder<List<PagePoint>>(
                tween: _CornersTween(end: target),
                duration: isStill
                    ? Duration.zero
                    : const Duration(milliseconds: 110),
                builder: (_, List<PagePoint> corners, _) => CustomPaint(
                  painter: OutlinePainter(
                    corners,
                    focus,
                    isFound: page != null,
                    hasDots: hasDots,
                    steady: outline.isTaken ? 1 : outline.steady,
                  ),
                ),
              ),
      ),
    );
  }
}

class _CornersTween extends Tween<List<PagePoint>> {
  _CornersTween({super.end});

  @override
  List<PagePoint> lerp(double t) => <PagePoint>[
    for (int i = 0; i < 4; i++)
      (
        x: begin![i].x + (end![i].x - begin![i].x) * t,
        y: begin![i].y + (end![i].y - begin![i].y) * t,
      ),
  ];
}

class OutlinePainter extends CustomPainter {
  const OutlinePainter(
    this.corners,
    this.focus, {
    this.isFound = true,
    this.hasDots = false,
    this.steady = 0,
  });
  final List<PagePoint>? corners;
  final PagePoint? focus;

  /// The corners are those of a page and not a guess.
  final bool isFound;
  final bool hasDots;

  /// How much of the waiting time is over; fills the dots.
  final double steady;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(PagePoint p) => Offset(p.x * size.width, p.y * size.height);
    final Color color = isFound ? AppColors.cameraDetection : Colors.white;
    final Paint line = Paint()
      ..color = isFound ? color : color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = isFound ? 2.2 : 1.2;
    if (corners != null) {
      final List<Offset> points = <Offset>[
        for (final PagePoint p in corners!) at(p),
      ];
      final Path path = Path()..addPolygon(points, true);
      if (isFound) {
        canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.12));
      }
      canvas.drawPath(path, line);
      if (hasDots) {
        for (final Offset p in points) {
          canvas
            ..drawCircle(p, 10, Paint()..color = const Color(0x66000000))
            ..drawCircle(
              p,
              9,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5,
            )
            ..drawCircle(p, 3 + 5 * steady, Paint()..color = color);
        }
      }
    }
    if (focus != null) {
      canvas.drawCircle(
        at(focus!),
        28,
        line
          ..color = AppColors.cameraAccent
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(OutlinePainter old) =>
      old.corners != corners ||
      old.focus != focus ||
      old.isFound != isFound ||
      old.hasDots != hasDots ||
      old.steady != steady;
}

/// Tells the user what the camera is waiting for.
String liveHint({
  required bool hasOutline,
  required double steady,
  required int seconds,
  required bool isAuto,
  required bool isCapturing,
  bool isTaken = false,
}) {
  if (isCapturing) return 'Hold steady • Taking the photo';
  if (!hasOutline) return 'Point the camera at a page';
  if (!isAuto || seconds == 0) return 'Page found • Tap to capture';
  if (isTaken) return 'Page taken • Show the next page';
  final int left = (seconds * (1 - steady)).ceil();
  return left > 0 && steady > 0 ? 'Hold steady • $left' : 'Hold steady';
}
