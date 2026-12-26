import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../annotation/domain/geometry.dart';
import '../../../annotation/domain/normalized_point.dart';
import '../../domain/saved_signature.dart';
import 'signature_strokes_painter.dart';
import '../../../../core/theme/app_colors.dart';

/// Interactive draggable & resizable signature box overlaid on a page.
class SignPlacementOverlay extends StatefulWidget {
  const SignPlacementOverlay({
    super.key,
    required this.signature,
    required this.center,
    required this.widthNorm,
    required this.pageAspect,
    required this.onChanged,
  });

  final SavedSignature signature;
  final NormalizedPoint center;
  final double widthNorm;
  final double pageAspect;
  final void Function(NormalizedPoint center, double widthNorm) onChanged;

  @override
  State<SignPlacementOverlay> createState() => _SignPlacementOverlayState();
}

class _SignPlacementOverlayState extends State<SignPlacementOverlay> {
  double _pinchStartWidth = 0.34;

  void _updatePositionAndSize(NormalizedPoint nextCenter, double nextWidth) {
    final double clampedWidth = nextWidth.clamp(0.10, 0.60);
    final double h =
        (clampedWidth * widget.signature.aspectRatio * widget.pageAspect).clamp(
          0.04,
          0.70,
        );
    final NormalizedRect rawRect = NormalizedRect(
      left: nextCenter.x - clampedWidth * 0.5,
      top: nextCenter.y - h * 0.5,
      width: clampedWidth,
      height: h,
    );
    final NormalizedRect clamped = clampRectToPage(rawRect);
    widget.onChanged(clamped.center, clampedWidth);
  }

  @override
  Widget build(BuildContext context) {
    // Handles sit on white paper, so they do not follow the theme.
    const Color primary = AppColors.cropFrame;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double pageW = box.maxWidth;
        final double pageH = box.maxHeight;
        final double clampedWidth = widget.widthNorm.clamp(0.10, 0.60);
        final double hNorm =
            (clampedWidth * widget.signature.aspectRatio * widget.pageAspect)
                .clamp(0.04, 0.70);
        final NormalizedRect rect = clampRectToPage(
          NormalizedRect(
            left: widget.center.x - clampedWidth * 0.5,
            top: widget.center.y - hNorm * 0.5,
            width: clampedWidth,
            height: hNorm,
          ),
        );

        final double leftPx = rect.left * pageW;
        final double topPx = rect.top * pageH;
        final double widthPx = rect.width * pageW;
        final double heightPx = rect.height * pageH;

        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned(
              left: leftPx,
              top: topPx,
              width: widthPx,
              height: heightPx,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (_) => _pinchStartWidth = widget.widthNorm,
                onScaleUpdate: (ScaleUpdateDetails d) {
                  if (d.pointerCount >= 2) {
                    _updatePositionAndSize(
                      widget.center,
                      _pinchStartWidth * d.scale,
                    );
                  } else {
                    final double dx = d.focalPointDelta.dx / pageW;
                    final double dy = d.focalPointDelta.dy / pageH;
                    _updatePositionAndSize(
                      widget.center.translate(dx, dy),
                      widget.widthNorm,
                    );
                  }
                },
                child: Semantics(
                  label: 'Signature ${widget.signature.name}. Drag to move.',
                  child: CustomPaint(
                    painter: _DashedBorderPainter(color: primary),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: CustomPaint(
                        painter: SignatureStrokesPainter(
                          strokes: widget.signature.strokes,
                          colorKey: widget.signature.colorKey,
                          widthNorm: widget.signature.widthNorm,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 48dp touch target centered on bottom-right corner for resizing.
            Positioned(
              left: leftPx + widthPx - 24,
              top: topPx + heightPx - 24,
              width: 48,
              height: 48,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (DragUpdateDetails d) {
                  final double nextWidth =
                      widget.widthNorm + (d.delta.dx / pageW);
                  _updatePositionAndSize(widget.center, nextWidth);
                },
                child: Semantics(
                  label: 'Resize signature',
                  child: Center(
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Symbols.open_in_full_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dash = 5;
    const double gap = 4;

    void drawDashedLine(Offset start, Offset end) {
      final double total = (end - start).distance;
      final Offset dir = (end - start) / total;
      double dist = 0;
      while (dist < total) {
        final double next = (dist + dash).clamp(0.0, total);
        canvas.drawLine(start + dir * dist, start + dir * next, paint);
        dist += dash + gap;
      }
    }

    drawDashedLine(Offset.zero, Offset(size.width, 0));
    drawDashedLine(Offset(size.width, 0), Offset(size.width, size.height));
    drawDashedLine(Offset(size.width, size.height), Offset(0, size.height));
    drawDashedLine(Offset(0, size.height), Offset.zero);
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
