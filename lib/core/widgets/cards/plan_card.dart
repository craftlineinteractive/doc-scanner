import 'package:flutter/material.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Subscription tier selection card designed for the Premium Paywall screen.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.title,
    required this.priceText,
    this.periodText,
    this.secondaryPriceText,
    this.badgeText,
    this.isSelected = false,
    required this.onTap,
  });

  final String title;
  final String priceText;
  final String? periodText;
  final String? secondaryPriceText;
  final String? badgeText;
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
        Material(
          color: isSelected
              ? docColors.accentButton
              : Theme.of(context).cardTheme.color,
          shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedCard),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: <Widget>[
                  // Radio circle indicator
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? fg : docColors.surfaceSubdued,
                    ),
                    alignment: Alignment.center,
                    child: isSelected
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: docColors.accentButton,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: AppTypography.headlineSm.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        if (secondaryPriceText != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            secondaryPriceText!,
                            style: AppTypography.bodySm.copyWith(color: quiet),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        priceText,
                        style: AppTypography.headlineSm.copyWith(
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      if (periodText != null)
                        Text(
                          periodText!,
                          style: AppTypography.bodySm.copyWith(
                            color: quiet,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (badgeText != null)
          Positioned(
            top: -10,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: docColors.goldTint,
                borderRadius: AppRadii.roundedPill,
              ),
              child: Text(
                badgeText!,
                style: AppTypography.labelSm.copyWith(
                  color: docColors.goldText,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
