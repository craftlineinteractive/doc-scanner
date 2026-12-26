import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_typography.dart';

/// Dark pill over a page, such as "Page 1 of 3".
class PageCountPill extends StatelessWidget {
  const PageCountPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.textPrimary.withValues(alpha: 0.85),
        borderRadius: AppRadii.roundedPill,
      ),
      child: Text(
        text,
        style: AppTypography.labelSm.copyWith(color: Colors.white),
      ),
    );
  }
}
