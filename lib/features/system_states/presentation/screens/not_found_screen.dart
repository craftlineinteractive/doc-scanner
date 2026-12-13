import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

/// Fallback screen rendered by GoRouter errorBuilder for unknown routes/deep links.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, this.onGoHome});

  final VoidCallback? onGoHome;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.link_off_rounded,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  "This page isn't available",
                  style: AppTypography.headlineMd.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'The link may be broken or the page was removed.',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: 200,
                  child: PrimaryButton(
                    label: 'Go to Home',
                    onPressed:
                        onGoHome ??
                        () => GoRouter.maybeOf(context)?.go(AppRoutes.home),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
