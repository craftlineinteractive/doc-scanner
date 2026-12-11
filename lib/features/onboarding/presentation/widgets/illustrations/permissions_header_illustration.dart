import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_shadows.dart';
import '../../../../../core/theme/doc_colors.dart';

/// Header illustration depicting a camera scanner hovering over a document page.
class PermissionsHeaderIllustration extends StatelessWidget {
  const PermissionsHeaderIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color cardSurface = Theme.of(context).cardTheme.color ?? Colors.white;

    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // Document card underneath
          Positioned(
            top: 44,
            left: 44,
            child: Container(
              width: 112,
              height: 138,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardSurface,
                borderRadius: AppRadii.roundedCard,
                border: Border.all(color: docColors.hairline),
                boxShadow: AppShadows.level1,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 8,
                    decoration: BoxDecoration(
                      color: docColors.primaryTint,
                      borderRadius: AppRadii.roundedPill,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (int i = 0; i < 4; i++) ...<Widget>[
                    Container(
                      width: i == 3 ? 52 : double.infinity,
                      height: 6,
                      decoration: BoxDecoration(
                        color: docColors.hairline,
                        borderRadius: AppRadii.roundedPill,
                      ),
                    ),
                    if (i < 3) const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),

          // Elevated camera circle badge overlapping bottom-right of page
          Positioned(
            bottom: 34,
            right: 36,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: context.docColors.accentButton,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: AppShadows.level2,
              ),
              child: const Icon(
                Symbols.photo_camera_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),

          // Small emerald check badge top-right of camera
          Positioned(
            bottom: 96,
            right: 34,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Icon(
                Symbols.check_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
