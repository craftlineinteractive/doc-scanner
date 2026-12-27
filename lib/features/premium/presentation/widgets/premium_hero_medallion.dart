import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Glowing Crown Hero Medallion header for Doc Scanner Pro paywall.
class PremiumHeroMedallion extends StatelessWidget {
  const PremiumHeroMedallion({super.key, this.title = 'Doc Scanner Pro'});

  final String title;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Column(
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: docColors.goldTint,
            borderRadius: AppRadii.roundedCard,
          ),
          alignment: Alignment.center,
          child: Icon(
            Symbols.workspace_premium_rounded,
            fill: 1,
            size: 38,
            color: docColors.goldText,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          style: AppTypography.headlineXl.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Scan without limits',
          style: AppTypography.bodyMd.copyWith(color: context.mutedText),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
