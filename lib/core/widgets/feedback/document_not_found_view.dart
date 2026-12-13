import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/primary_button.dart';

/// Shared missing-document view shown when [resolveDocument] returns not found.
class DocumentNotFoundView extends StatelessWidget {
  const DocumentNotFoundView({
    super.key,
    this.homeRoute = '/home',
    this.onGoHome,
  });

  final String homeRoute;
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
                    color: docColors.surfaceSubdued,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Symbols.find_in_page_rounded,
                    size: 40,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Document not found',
                  style: AppTypography.headlineMd.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'It may have been deleted or moved.',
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
                        onGoHome ?? () => GoRouter.maybeOf(context)?.go(homeRoute),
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
