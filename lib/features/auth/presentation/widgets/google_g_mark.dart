import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Multi-color Google "G" emblem drawn with vector arcs (no network assets).
class GoogleGMark extends StatelessWidget {
  const GoogleGMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double strokeWidth = size.width * 0.22;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width - strokeWidth) / 2;
    final Rect oval = Rect.fromCircle(center: center, radius: radius);

    // Painter color exceptions: standard 4-color Google brand emblem arcs.
    final Paint bluePaint = _arcPaint(const Color(0xFF4285F4), strokeWidth);
    final Paint greenPaint = _arcPaint(const Color(0xFF34A853), strokeWidth);
    final Paint yellowPaint = _arcPaint(const Color(0xFFFBBC05), strokeWidth);
    final Paint redPaint = _arcPaint(const Color(0xFFEA4335), strokeWidth);

    // Red top arc
    canvas.drawArc(oval, -math.pi * 0.80, math.pi * 0.58, false, redPaint);
    // Yellow left arc
    canvas.drawArc(oval, math.pi * 0.78, math.pi * 0.44, false, yellowPaint);
    // Green bottom arc
    canvas.drawArc(oval, math.pi * 0.16, math.pi * 0.64, false, greenPaint);
    // Blue right arc + horizontal bar
    canvas.drawArc(oval, -math.pi * 0.06, math.pi * 0.25, false, bluePaint);
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius, center.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt,
    );
  }

  Paint _arcPaint(Color color, double strokeWidth) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
