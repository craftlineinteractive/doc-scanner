import 'package:flutter/material.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';

/// Non-interactive 3-dot progress indicator for the onboarding carousel.
class OnboardingPageDots extends StatelessWidget {
  const OnboardingPageDots({
    super.key,
    required this.currentPage,
    required this.pageCount,
  });

  final int currentPage;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration duration = disableAnimations
        ? Duration.zero
        : AppDurations.fast;

    return Semantics(
      label: 'Page ${currentPage + 1} of $pageCount',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(pageCount, (int index) {
          final bool isActive = index == currentPage;
          return AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive
                  ? Theme.of(context).colorScheme.primary
                  : docColors.hairline,
              borderRadius: AppRadii.roundedPill,
            ),
          );
        }),
      ),
    );
  }
}
