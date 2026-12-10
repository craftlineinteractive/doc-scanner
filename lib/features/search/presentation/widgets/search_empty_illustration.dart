import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/doc_colors.dart';

/// Magnifying glass over an empty document illustration for Search no-results state.
class SearchEmptyIllustration extends StatelessWidget {
  const SearchEmptyIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return SizedBox(
      width: 148,
      height: 148,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: docColors.primaryTint,
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 76,
            height: 94,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? Colors.white,
              borderRadius: AppRadii.roundedCard,
              border: Border.all(color: docColors.hairline),
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 30,
                  height: 6,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    borderRadius: AppRadii.roundedPill,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 5,
                  decoration: BoxDecoration(
                    color: docColors.hairline,
                    borderRadius: AppRadii.roundedPill,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 38,
                  height: 5,
                  decoration: BoxDecoration(
                    color: docColors.hairline,
                    borderRadius: AppRadii.roundedPill,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            bottom: 14,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).cardTheme.color ?? Colors.white,
                  width: 3,
                ),
                boxShadow: AppShadows.level2,
              ),
              child: const Icon(
                Symbols.search_off_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
