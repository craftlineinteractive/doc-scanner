import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/brand/illustration_frame.dart';

/// Responsive slide body for an onboarding page that scales its illustration on
/// shorter phones and falls back to scrolling when text scale is elevated.
class OnboardingSlideContent extends StatelessWidget {
  const OnboardingSlideContent({
    super.key,
    required this.illustration,
    required this.headline,
    required this.subtitle,
  });

  final Widget illustration;
  final String headline;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxIllustrationSize = (constraints.maxHeight * 0.56).clamp(
          112.0,
          280.0,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  height: maxIllustrationSize,
                  child: IllustrationFrame(
                    maxSize: maxIllustrationSize,
                    minSize: 100,
                    child: illustration,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  headline,
                  style: AppTypography.headlineLg.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    subtitle,
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        );
      },
    );
  }
}
