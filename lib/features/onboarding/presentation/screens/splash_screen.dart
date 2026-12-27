import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/app_version_info.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../application/first_run_provider.dart';
import '../../../guide/application/guide_provider.dart';
import '../../../settings/application/settings_coordinator.dart';
import '../../../settings/application/settings_provider.dart';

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
    final GoRouter router = GoRouter.of(context);
    final bool onboardingDone = ref.read(firstRunProvider).onboardingDone;
    final bool readFailed = ref.read(firstRunReadFailedProvider);
    // The app was closed during the first steps, before the Pro screen.
    final bool wantsPro =
        onboardingDone && !readFailed && !ref.read(guideProvider).isProStartShown;
    context.go(
      wantsPro
          ? AppRoutes.proStart
          : (onboardingDone || readFailed)
          ? AppRoutes.home
          : AppRoutes.onboarding,
    );
    // Above Home, so Back leads there.
    if (onboardingDone && !wantsPro && ref.read(settingsProvider).cameraAsHome) {
      unawaited(router.push(AppRoutes.camera));
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bool animateMotion = widget.auto && !disableAnimations;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // The logo sits in the middle of the whole window, exactly where Android's
      // launch screen shows it.
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Spacer(),
          const Center(child: AppLogo(size: 96)),
          Expanded(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) =>
                    SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: _SplashDetails(animateMotion: animateMotion),
                      ),
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashDetails extends ConsumerWidget {
  const _SplashDetails({required this.animateMotion});

  final bool animateMotion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Column(
          children: <Widget>[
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
              style: AppTypography.bodyLg.copyWith(color: context.mutedText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
        Column(
          children: <Widget>[
            _SplashProgressBar(animateMotion: animateMotion),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Version ${ref.watch(appVersionProvider).versionName}',
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ],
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
