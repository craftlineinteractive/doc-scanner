import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/app_version_info.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../application/first_run_provider.dart';
import '../../../settings/application/settings_coordinator.dart';

/// Launch splash screen featuring the AppLogo, tagline, animated progress bar,
/// and automatic 1.8s handoff into onboarding or home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.auto = true});

  final bool auto;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _autoAdvanceDelay = Duration(milliseconds: 1800);
  Timer? _advanceTimer;

  @override
  void initState() {
    super.initState();
    if (widget.auto) {
      _advanceTimer = Timer(_autoAdvanceDelay, _navigateNext);
    }
  }

  void _navigateNext() {
    if (!mounted) return;
    final bool onboardingDone = ref.read(firstRunProvider).onboardingDone;
    final bool readFailed = ref.read(firstRunReadFailedProvider);
    context.go(
      (onboardingDone || readFailed) ? AppRoutes.home : AppRoutes.onboarding,
    );
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color topColor = Theme.of(context).colorScheme.surface;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bool animateMotion = widget.auto && !disableAnimations;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[topColor, docColors.primaryTint],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Spacer(flex: 2),
                  AppLogo(size: 96, animateScanLine: animateMotion),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    AppStrings.appName,
                    style: AppTypography.headlineXl.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Scan. Enhance. Organize.',
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(flex: 3),
                  _SplashProgressBar(animateMotion: animateMotion),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Version ${ref.watch(appVersionProvider).versionName}',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashProgressBar extends StatelessWidget {
  const _SplashProgressBar({required this.animateMotion});

  final bool animateMotion;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    final Widget fillBar = Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: animateMotion ? 140 : 96,
        height: 3,
        decoration: BoxDecoration(
          color: docColors.accentButton,
          borderRadius: AppRadii.roundedPill,
        ),
      ),
    );

    return Container(
      width: 140,
      height: 3,
      decoration: BoxDecoration(
        color: docColors.hairline,
        borderRadius: AppRadii.roundedPill,
      ),
      clipBehavior: Clip.antiAlias,
      child: animateMotion
          ? fillBar.animate().scaleX(
              begin: 0.15,
              end: 1.0,
              alignment: Alignment.centerLeft,
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
            )
          : fillBar,
    );
  }
}
