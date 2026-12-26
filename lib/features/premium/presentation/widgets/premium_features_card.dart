import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../data/mock_plans.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';

/// 2-column checklist card displaying 8 premium features with green check icons.
class PremiumFeaturesCard extends StatelessWidget {
  const PremiumFeaturesCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < mockPremiumFeatures.length; i += 2) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: _FeatureItem(label: mockPremiumFeatures[i])),
                const SizedBox(width: 12),
                if (i + 1 < mockPremiumFeatures.length)
                  Expanded(
                    child: _FeatureItem(label: mockPremiumFeatures[i + 1]),
                  )
                else
                  const Spacer(),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: context.docColors.successTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              Symbols.check_rounded,
              color: context.docColors.successText,
              size: 14,
              weight: 700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: AppTypography.bodySm.copyWith(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
