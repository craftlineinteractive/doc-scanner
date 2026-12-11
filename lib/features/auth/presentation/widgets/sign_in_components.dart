import 'package:flutter/material.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import 'google_g_mark.dart';

/// Vertical trust-pillar icon and label displayed above sign-in CTA.
class SignInTrustBadge extends StatelessWidget {
  const SignInTrustBadge({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: surface,
            shape: BoxShape.circle,
            border: Border.all(color: docColors.hairline),
            boxShadow: AppShadows.level1,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 22,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.labelMd.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Outlined card-style Google Sign-In button with loading and retry labels.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.isLoading,
    required this.isError,
    required this.onPressed,
  });

  final bool isLoading;
  final bool isError;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;
    final Color textColor = Theme.of(context).colorScheme.onSurface;
    final String label = isLoading
        ? 'Signing in...'
        : (isError ? 'Try again' : 'Continue with Google');

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: AppRadii.roundedInput,
          border: Border.all(color: docColors.hairline),
          boxShadow: AppShadows.level1,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadii.roundedInput,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (isLoading)
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    )
                  else
                    const GoogleGMark(size: 20),
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                    child: Text(
                      label,
                      style: AppTypography.headlineSm.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
