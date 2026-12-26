import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../constants/app_strings.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Filled card affordance promoting PRO membership upgrades with crown iconography.
class PremiumUpsellCard extends StatelessWidget {
  const PremiumUpsellCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Material(
        color: docColors.accentButton,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: docColors.goldTint,
                    borderRadius: AppRadii.roundedTile,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Symbols.workspace_premium_rounded,
                    color: docColors.goldText,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppStrings.upgradeToPremium,
                        style: AppTypography.headlineSm.copyWith(
                          color: docColors.onAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.unlockAllFeatures,
                        style: AppTypography.bodySm.copyWith(
                          color: docColors.onAccent.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Symbols.chevron_right_rounded,
                  color: docColors.onAccent.withValues(alpha: 0.75),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
