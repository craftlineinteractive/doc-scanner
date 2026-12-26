import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Gold-accented PRO status pill for headers and subscription upsells.
class ProPill extends StatelessWidget {
  const ProPill({super.key, this.onTap, this.label = 'PRO'});

  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    final Widget pill = Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: docColors.goldTint,
        borderRadius: AppRadii.roundedPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Symbols.workspace_premium_rounded,
            color: docColors.goldText,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.labelMd.copyWith(
              color: docColors.goldText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedPill,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(widthFactor: 1, child: pill),
        ),
      );
    }
    return pill;
  }
}
