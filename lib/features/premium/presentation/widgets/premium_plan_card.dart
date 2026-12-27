import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../domain/premium_plan.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';

/// Selectable subscription plan card with pricing, badges, and radio indicator.
class PremiumPlanCard extends StatelessWidget {
  const PremiumPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  final PremiumPlan plan;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color fg = isSelected
        ? docColors.onAccent
        : Theme.of(context).colorScheme.onSurface;
    final Color quiet = isSelected
        ? fg.withValues(alpha: 0.78)
        : context.mutedText;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Main Card Container
        InkWell(
          onTap: onTap,
          borderRadius: AppRadii.roundedCard,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: isSelected
                  ? docColors.accentButton
                  : Theme.of(context).cardTheme.color,
              borderRadius: AppRadii.roundedCard,
            ),
            child: Row(
              children: <Widget>[
                // Radio indicator
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: isSelected ? fg : docColors.surfaceSubdued,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Symbols.check_rounded,
                      size: 15,
                      color: isSelected
                          ? docColors.accentButton
                          : docColors.switchOff,
                      weight: 700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Title, trial chip, and description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: <Widget>[
                          Text(
                            plan.title,
                            style: AppTypography.headlineSm.copyWith(color: fg),
                          ),
                          if (plan.trialChip != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? fg.withValues(alpha: 0.16)
                                    : docColors.surfaceSubdued,
                                borderRadius: AppRadii.roundedSm,
                              ),
                              child: Text(
                                plan.trialChip!,
                                style: AppTypography.labelSm.copyWith(
                                  color: fg,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        plan.description,
                        style: AppTypography.bodySm.copyWith(color: quiet),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Pricing column; very large text must not push the title out.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 92),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            Text(
                              plan.price,
                              style: AppTypography.headlineSm.copyWith(
                                color: fg,
                              ),
                            ),
                            if (plan.periodLabel.isNotEmpty)
                              Text(
                                plan.periodLabel,
                                style: AppTypography.bodySm.copyWith(
                                  color: quiet,
                                ),
                              ),
                          ],
                        ),
                        Text(
                          plan.subtext,
                          style: AppTypography.bodySm.copyWith(color: quiet),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Optional Top-Right Overlapping Badge ("Best Value · Save 60%")
        if (plan.badgeLabel != null)
          Positioned(
            top: -10,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: docColors.goldTint,
                borderRadius: AppRadii.roundedPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Symbols.stars_rounded,
                    fill: 1.0,
                    size: 13,
                    color: docColors.goldText,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    plan.badgeLabel!,
                    style: AppTypography.labelSm.copyWith(
                      color: docColors.goldText,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
