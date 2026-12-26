import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/doc_colors.dart';

/// Page 3 illustration: cloud with padlock, Drive-style folder, connected
/// smartphone over a dotted path, and emerald shield with checkmark.
class OnboardingBackupIllustration extends StatelessWidget {
  const OnboardingBackupIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(240, 240),
      painter: _OnboardingBackupPainter(
        accent: Theme.of(context).colorScheme.primary,
        accentTint: context.docColors.primaryTint,
      ),
    );
  }
}

class _OnboardingBackupPainter extends CustomPainter {
  const _OnboardingBackupPainter({
    required this.accent,
    required this.accentTint,
  });

  final Color accent;
  final Color accentTint;
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Cloud silhouette at top center (allowed painter exception: white cloud).
    final Path cloudPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.22, h * 0.24, w * 0.56, h * 0.22),
          const Radius.circular(26),
        ),
      )
      ..addOval(Rect.fromCircle(center: Offset(w * 0.42, h * 0.24), radius: 28))
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.58, h * 0.27), radius: 22),
      );

    canvas.drawPath(
      cloudPath.shift(const Offset(0, 4)),
      Paint()..color = const Color(0x14000000),
    );
    canvas.drawPath(cloudPath, Paint()..color = const Color(0xFFFFFFFF));

    // Padlock inside the white cloud.
    final RRect lockBody = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.48, h * 0.35),
        width: 22,
        height: 18,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(lockBody, Paint()..color = AppColors.textPrimary);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.48, h * 0.29),
        width: 14,
        height: 14,
      ),
      3.14159,
      3.14159,
      false,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    // Emerald security shield with check at top-right of cloud.
    final Offset shieldCenter = Offset(w * 0.74, h * 0.24);
    final Path shieldPath = Path()
      ..moveTo(shieldCenter.dx, shieldCenter.dy - 17)
      ..lineTo(shieldCenter.dx + 14, shieldCenter.dy - 11)
      ..lineTo(shieldCenter.dx + 13, shieldCenter.dy + 4)
      ..quadraticBezierTo(
        shieldCenter.dx,
        shieldCenter.dy + 19,
        shieldCenter.dx,
        shieldCenter.dy + 19,
      )
      ..quadraticBezierTo(
        shieldCenter.dx,
        shieldCenter.dy + 19,
        shieldCenter.dx - 13,
        shieldCenter.dy + 4,
      )
      ..lineTo(shieldCenter.dx - 14, shieldCenter.dy - 11)
      ..close();
    canvas.drawPath(shieldPath, Paint()..color = AppColors.success);
    // Painter color exception: white check on emerald shield.
    canvas.drawPath(
      Path()
        ..moveTo(shieldCenter.dx - 6, shieldCenter.dy)
        ..lineTo(shieldCenter.dx - 1, shieldCenter.dy + 5)
        ..lineTo(shieldCenter.dx + 7, shieldCenter.dy - 5),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.4,
    );

    // Dotted sync path from phone (bottom left) to cloud (top center).
    final Paint dotPaint = Paint()..color = accent;
    for (int i = 0; i < 6; i++) {
      final double t = i / 5.0;
      final double dx = w * (0.34 + 0.14 * t);
      final double dy = h * (0.64 - 0.16 * t);
      canvas.drawCircle(Offset(dx, dy), 2.5, dotPaint);
    }

    // Phone bottom-left (allowed painter exception: dark ink frame).
    final RRect phoneRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.20, h * 0.56, 46, 78),
      const Radius.circular(10),
    );
    canvas.drawRRect(phoneRect, Paint()..color = const Color(0xFF14171C));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.20 + 4, h * 0.56 + 6, 38, 66),
        const Radius.circular(6),
      ),
      Paint()..color = accentTint,
    );

    // Drive-style folder bottom-right.
    final RRect folderCard = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.54, h * 0.58, 68, 52),
      const Radius.circular(10),
    );
    canvas.drawRRect(folderCard, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      folderCard,
      Paint()
        ..color = AppColors.hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Colored Drive accent bars inside folder.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.54 + 10, h * 0.58 + 14, 48, 8),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.primaryTint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.54 + 10, h * 0.58 + 28, 30, 8),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.categoryEmeraldTint,
    );
  }

  @override
  bool shouldRepaint(covariant _OnboardingBackupPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.accentTint != accentTint;
  }
}
