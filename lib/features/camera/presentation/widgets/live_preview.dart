import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../../core/theme/app_colors.dart';
import '../../application/live_camera_provider.dart';
import '../../domain/scan_camera.dart';

/// The camera's own picture, never stretched, with the outline of the page.
/// Tap to focus, pinch to zoom.
class LivePreview extends ConsumerStatefulWidget {
  const LivePreview({super.key, this.overlay});

  /// Drawn over the picture and under the outline, such as the grid.
  final Widget? overlay;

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
    return Center(
      child: AspectRatio(
        aspectRatio: layout.aspect,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) =>
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (TapUpDetails d) => camera.focusAt((
                  x: (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
                  y: (d.localPosition.dy / box.maxHeight).clamp(0.0, 1.0),
                )),
                onScaleStart: (_) =>
                    _zoomAtStart = ref.read(liveCameraProvider).zoom,
                onScaleUpdate: (ScaleUpdateDetails d) {
                  if (d.pointerCount > 1) {
                camera.setZoom(_zoomAtStart * d.scale);
              }
                },
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      picture,
                      ?widget.overlay,
                      const _Outline(),
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

/// Only this part is drawn again with every frame.
class _Outline extends ConsumerWidget {
  const _Outline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (List<PagePoint>? corners, PagePoint? focus) = ref.watch(
      liveCameraProvider.select(
        (LiveCameraState s) => (s.outline.corners, s.focusPoint),
      ),
    );
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: OutlinePainter(corners, focus)),
      ),
    );
  }
}

class OutlinePainter extends CustomPainter {
  const OutlinePainter(this.corners, this.focus);
  final List<PagePoint>? corners;
  final PagePoint? focus;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(PagePoint p) => Offset(p.x * size.width, p.y * size.height);
    final Paint line = Paint()
      ..color = AppColors.cameraDetection
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.2;
    if (corners != null) {
      final Path path = Path()
        ..addPolygon(<Offset>[for (final PagePoint p in corners!) at(p)], true);
      canvas
        ..drawPath(
          path,
          Paint()..color = AppColors.cameraDetection.withValues(alpha: 0.12),
        )
        ..drawPath(path, line);
    }
    if (focus != null) {
      canvas.drawCircle(at(focus!), 28, line..color = AppColors.cameraAccent);
    }
  }

  @override
  bool shouldRepaint(OutlinePainter old) =>
      old.corners != corners || old.focus != focus;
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
