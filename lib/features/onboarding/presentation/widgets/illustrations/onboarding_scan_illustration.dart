import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';

/// Page 1 illustration: tilted smartphone scanning a document with emerald
/// edge detection outline, corner dots, and floating verified check badge.
class OnboardingScanIllustration extends StatelessWidget {
  const OnboardingScanIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(240, 240),
      painter: _OnboardingScanPainter(),
    );
  }
}

class _OnboardingScanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Soft decorative indigo circles (allowed painter exception).
    final Paint softShape = Paint()..color = const Color(0x224F46E5);
    canvas.drawCircle(Offset(w * 0.18, h * 0.28), 16, softShape);
    canvas.drawCircle(Offset(w * 0.84, h * 0.72), 12, softShape);

    // Paper document lying at center-left with slight tilt.
    canvas.save();
    canvas.translate(w * 0.50, h * 0.54);
    canvas.rotate(-0.08);

    final RRect paperRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-64, -76, 128, 152),
      const Radius.circular(12),
    );
    // Painter color exception: crisp white paper card and subtle shadow.
    canvas.drawRRect(
      paperRect.shift(const Offset(0, 6)),
      Paint()..color = const Color(0x181E2340),
    );
    canvas.drawRRect(paperRect, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      paperRect,
      Paint()
        ..color = AppColors.hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Faux document text lines (allowed painter exception).
    final Paint barPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    canvas.drawLine(const Offset(-42, -46), const Offset(20, -46), barPaint);
    canvas.drawLine(const Offset(-42, -26), const Offset(42, -26), barPaint);
    canvas.drawLine(const Offset(-42, -8), const Offset(34, -8), barPaint);
    canvas.drawLine(const Offset(-42, 12), const Offset(40, 12), barPaint);
    canvas.drawLine(const Offset(-42, 32), const Offset(16, 32), barPaint);

    // Green edge-detection quadrilateral + 4 corner dots.
    const Rect quad = Rect.fromLTWH(-54, -66, 108, 132);
    final Paint detectPaint = Paint()
      ..color = AppColors.cameraDetection
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRect(quad, detectPaint);

    final Paint dotFill = Paint()..color = AppColors.cameraDetection;
    // Painter color exception: white dot center ring.
    final Paint dotBorder = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final Offset corner in <Offset>[
      quad.topLeft,
      quad.topRight,
      quad.bottomLeft,
      quad.bottomRight,
    ]) {
      canvas.drawCircle(corner, 5.5, dotFill);
      canvas.drawCircle(corner, 5.5, dotBorder);
    }
    canvas.restore();

    // Tilted smartphone frame hovering over right edge of document.
    canvas.save();
    canvas.translate(w * 0.67, h * 0.44);
    canvas.rotate(0.16);
    final RRect phoneBody = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-34, -62, 68, 124),
      const Radius.circular(14),
    );
    // Painter color exception: dark slate device bezel for contrast.
    canvas.drawRRect(phoneBody, Paint()..color = const Color(0xFF1E2340));
    final RRect phoneScreen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-28, -52, 56, 104),
      const Radius.circular(9),
    );
    canvas.drawRRect(phoneScreen, Paint()..color = const Color(0xFF282D4F));
    // Viewfinder highlight inside screen.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -34, 40, 62),
        const Radius.circular(4),
      ),
      Paint()
        ..color = AppColors.cameraDetection
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();

    // Floating emerald check badge top-right.
    final Offset badgeCenter = Offset(w * 0.77, h * 0.23);
    canvas.drawCircle(badgeCenter, 18, Paint()..color = AppColors.success);
    // Painter color exception: white check icon stroke.
    final Paint checkPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.2;
    final Path checkPath = Path()
      ..moveTo(badgeCenter.dx - 7, badgeCenter.dy + 1)
      ..lineTo(badgeCenter.dx - 2, badgeCenter.dy + 6)
      ..lineTo(badgeCenter.dx + 8, badgeCenter.dy - 5);
    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
