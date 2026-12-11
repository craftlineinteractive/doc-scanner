import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_shadows.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/theme/doc_colors.dart';

/// Page 2 illustration: split-enhanced document card (dull shadow left vs crisp
/// clean right), two floating filter chips, and a stack of 3 pastel folders.
class OnboardingEnhanceIllustration extends StatelessWidget {
  const OnboardingEnhanceIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;
    final DocColors docColors = context.docColors;

    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(240, 240),
            painter: _OnboardingEnhancePainter(accent: primary),
          ),
          // Floating filter chip 1 (Auto Enhance)
          Positioned(
            top: 28,
            left: 16,
            child: _FilterChipBadge(
              label: 'Auto Enhance',
              background: docColors.accentButton,
              foreground: Colors.white,
            ),
          ),
          // Floating filter chip 2 (Vivid Light)
          Positioned(
            top: 56,
            right: 12,
            child: _FilterChipBadge(
              label: 'Vivid Light',
              background: Theme.of(context).cardTheme.color ?? Colors.white,
              foreground: primary,
              borderColor: docColors.hairline,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipBadge extends StatelessWidget {
  const _FilterChipBadge({
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.roundedPill,
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: AppShadows.level1,
      ),
      child: Text(
        label,
        style: AppTypography.labelSm.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OnboardingEnhancePainter extends CustomPainter {
  const _OnboardingEnhancePainter({required this.accent});

  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Split page card in the middle.
    final RRect pageRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.26, w * 0.56, h * 0.56),
      const Radius.circular(14),
    );
    final double midX = w * 0.50;

    canvas.save();
    canvas.clipRRect(pageRRect);
    // Left half: dull/shadowy gray (allowed painter exception).
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.26, w * 0.28, h * 0.56),
      Paint()..color = const Color(0xFFD5DAE6),
    );
    // Right half: bright clean white (allowed painter exception).
    canvas.drawRect(
      Rect.fromLTWH(midX, h * 0.26, w * 0.28, h * 0.56),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    // Simulated lines darker on left, crisp indigo-slate on right (allowed exceptions).
    final Paint dullLines = Paint()
      ..color = const Color(0xFF9AA1B4)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.5;
    final Paint cleanLines = Paint()
      ..color = const Color(0xFF334155)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.5;
    for (int i = 0; i < 4; i++) {
      final double y = h * (0.37 + i * 0.085);
      canvas.drawLine(Offset(w * 0.29, y), Offset(midX - 4, y), dullLines);
      canvas.drawLine(Offset(midX + 4, y), Offset(w * 0.71, y), cleanLines);
    }
    canvas.restore();

    // Card border + glowing vertical split divider.
    canvas.drawRRect(
      pageRRect,
      Paint()
        ..color = AppColors.hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawLine(
      Offset(midX, h * 0.24),
      Offset(midX, h * 0.84),
      Paint()
        ..color = accent
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Small stack of three pastel folders at bottom-right.
    final List<Color> tints = <Color>[
      AppColors.categoryRoseTint,
      AppColors.categoryOrangeTint,
      AppColors.categoryIndigoTint,
    ];
    final List<Color> strokes = <Color>[
      AppColors.categoryEmerald,
      AppColors.categoryOrange,
      AppColors.categoryIndigo,
    ];
    tints[0] = AppColors.categoryEmeraldTint;

    for (int i = 0; i < 3; i++) {
      final double fx = w * (0.52 + i * 0.08);
      final double fy = h * (0.72 + i * 0.04);
      final RRect folder = RRect.fromRectAndRadius(
        Rect.fromLTWH(fx, fy, 42, 30),
        const Radius.circular(7),
      );
      canvas.drawRRect(folder, Paint()..color = tints[i]);
      canvas.drawRRect(
        folder,
        Paint()
          ..color = strokes[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingEnhancePainter oldDelegate) =>
      oldDelegate.accent != accent;
}
