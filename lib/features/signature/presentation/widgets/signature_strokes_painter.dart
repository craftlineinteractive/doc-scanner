import 'package:flutter/material.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../../annotation/domain/normalized_point.dart';

/// Paints normalized signature [strokes] using quadratic smoothing.
class SignatureStrokesPainter extends CustomPainter {
  const SignatureStrokesPainter({
    required this.strokes,
    required this.colorKey,
    required this.widthNorm,
    this.activeStroke,
    this.showBaseline = false,
  });

  final List<List<NormalizedPoint>> strokes;
  final List<NormalizedPoint>? activeStroke;
  final String colorKey;
  final double widthNorm;
  final bool showBaseline;

  @override
  void paint(Canvas canvas, Size size) {
    if (showBaseline) {
      final Paint linePaint = Paint()
        // Fixed light guide line on white signature paper pad.
        ..color = const Color(0xFFDDE2EE)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      final double y = size.height * 0.74;
      canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), linePaint);
    }

    final Paint paint = Paint()
      ..color = AnnotationPalette.colorForKey(colorKey)
      ..strokeWidth = (widthNorm * size.width).clamp(1.2, 14.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final List<NormalizedPoint> stroke in strokes) {
      _drawStroke(canvas, size, stroke, paint);
    }
    if (activeStroke != null && activeStroke!.isNotEmpty) {
      _drawStroke(canvas, size, activeStroke!, paint);
    }
  }

  void _drawStroke(
    Canvas canvas,
    Size size,
    List<NormalizedPoint> points,
    Paint paint,
  ) {
    if (points.isEmpty) return;
    if (points.length == 1) {
      final Offset c = Offset(
        points.first.x * size.width,
        points.first.y * size.height,
      );
      canvas.drawCircle(
        c,
        paint.strokeWidth * 0.5,
        Paint()
          ..color = paint.color
          ..style = PaintingStyle.fill,
      );
      return;
    }

    final Path path = Path()
      ..moveTo(points.first.x * size.width, points.first.y * size.height);
    for (int i = 1; i < points.length - 1; i++) {
      final Offset p1 = Offset(
        points[i].x * size.width,
        points[i].y * size.height,
      );
      final Offset p2 = Offset(
        points[i + 1].x * size.width,
        points[i + 1].y * size.height,
      );
      final Offset mid = Offset((p1.dx + p2.dx) * 0.5, (p1.dy + p2.dy) * 0.5);
      path.quadraticBezierTo(p1.dx, p1.dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.x * size.width, points.last.y * size.height);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SignatureStrokesPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.activeStroke != activeStroke ||
        oldDelegate.colorKey != colorKey ||
        oldDelegate.widthNorm != widthNorm ||
        oldDelegate.showBaseline != showBaseline;
  }
}
