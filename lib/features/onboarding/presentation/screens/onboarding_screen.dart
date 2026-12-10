import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../application/first_run_provider.dart';
import '../../application/onboarding_page_provider.dart';
import '../widgets/illustrations/onboarding_backup_illustration.dart';
import '../widgets/illustrations/onboarding_enhance_illustration.dart';
import '../widgets/illustrations/onboarding_scan_illustration.dart';
import '../widgets/onboarding_page_dots.dart';
import '../widgets/onboarding_slide_content.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.headline,
    required this.subtitle,
    required this.ctaLabel,
    required this.illustration,
  });

  final String headline;
  final String subtitle;
  final String ctaLabel;
  final Widget illustration;
}

const List<_OnboardingSlideData> _kSlides = <_OnboardingSlideData>[
  _OnboardingSlideData(
    headline: 'Scan Anything Instantly',
    subtitle:
        'Documents, books, ID cards, QR codes and printed text, captured with automatic edge detection.',
    ctaLabel: 'Continue',
    illustration: OnboardingScanIllustration(),
  ),
  _OnboardingSlideData(
    headline: 'Enhance and Organize',
    subtitle:
        'Auto filters, crop and page tools make every scan look perfect. Keep everything tidy in folders.',
    ctaLabel: 'Continue',
    illustration: OnboardingEnhanceIllustration(),
  ),
  _OnboardingSlideData(
    headline: 'Backup to Your Own Google Drive',
    subtitle:
        'Your documents stay private. We never store your files on our servers. Everything lives in your own Drive.',
    ctaLabel: 'Get Started',
    illustration: OnboardingBackupIllustration(),
  ),
];

/// Three-page first-run onboarding carousel with swipe and CTA navigation.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.initialPage = 1});

  /// 1-based page parameter (1..3) for gallery and deep-link testing.
  final int initialPage;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = (widget.initialPage - 1).clamp(0, _kSlides.length - 1);
    _pageController = PageController(initialPage: _currentPage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(onboardingPageProvider.notifier).setPage(_currentPage);
    });
  }

  @override
  void didUpdateWidget(covariant OnboardingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPage != oldWidget.initialPage) {
      final int target = (widget.initialPage - 1).clamp(0, _kSlides.length - 1);
      _currentPage = target;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pageController.jumpToPage(target);
        ref.read(onboardingPageProvider.notifier).setPage(target);
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    final int clamped = index.clamp(0, _kSlides.length - 1);
    setState(() => _currentPage = clamped);
    ref.read(onboardingPageProvider.notifier).setPage(clamped);

    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _pageController.jumpToPage(clamped);
    } else {
      _pageController.animateToPage(
        clamped,
        duration: AppDurations.normal,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _finishOnboarding() {
    ref.read(firstRunProvider.notifier).markOnboardingDone();
    context.push(AppRoutes.permissions);
  }

  void _handleContinue() {
    if (_currentPage < _kSlides.length - 1) {
      _goToPage(_currentPage + 1);
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final _OnboardingSlideData activeSlide = _kSlides[_currentPage];
    final bool showSkip = _currentPage < _kSlides.length - 1;

    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && _currentPage > 0) {
          _goToPage(_currentPage - 1);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              // Top bar reserving steady height across all 3 pages.
              SizedBox(
                height: 52,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Spacer(),
                      if (showSkip)
                        TextActionButton(
                          label: 'Skip',
                          onPressed: _finishOnboarding,
                        ),
                    ],
                  ),
                ),
              ),

              // Slide pager
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _kSlides.length,
                  onPageChanged: (int index) {
                    setState(() => _currentPage = index);
                    ref.read(onboardingPageProvider.notifier).setPage(index);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final _OnboardingSlideData slide = _kSlides[index];
                    return OnboardingSlideContent(
                      illustration: slide.illustration,
                      headline: slide.headline,
                      subtitle: slide.subtitle,
                    );
                  },
                ),
              ),

              // Bottom controls (dots + primary CTA)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.sm,
                  AppSpacing.screenMargin,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    OnboardingPageDots(
                      currentPage: _currentPage,
                      pageCount: _kSlides.length,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: activeSlide.ctaLabel,
                      onPressed: _handleContinue,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
