import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../constants/app_strings.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/primary_button.dart';

/// Navigation drawer header displayed when the user is signed out.
class DrawerHeaderSignedOut extends StatelessWidget {
  const DrawerHeaderSignedOut({super.key, this.onSignInTap, this.onHeaderTap});

  final VoidCallback? onSignInTap;
  final VoidCallback? onHeaderTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Container(
      decoration: BoxDecoration(color: Theme.of(context).cardTheme.color),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).top,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: onHeaderTap,
            borderRadius: AppRadii.roundedInput,
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: docColors.accentButton,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.cloud_off_rounded,
                    color: docColors.onAccent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Back up your documents',
                        style: AppTypography.headlineSm.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.signInSubtitle,
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: AppStrings.signInWithGoogle,
              icon: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  'G',
                  style: AppTypography.bodySm.copyWith(
                    color: Color(0xFF4285F4),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              onPressed: onSignInTap,
            ),
          ),
        ],
      ),
    );
  }
}
