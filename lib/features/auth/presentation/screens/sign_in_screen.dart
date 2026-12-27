import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../guide/application/guide_provider.dart';
import '../../../onboarding/application/first_run_provider.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/no_internet_view.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../system_states/domain/connectivity_status.dart';
import '../../application/sign_in_provider.dart';
import '../widgets/sign_in_components.dart';

/// Optional Google Drive backup sign-in screen at the end of first-run setup.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.initialState});

  /// Gallery preview override ('idle', 'loading', 'error').
  final String? initialState;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(AppRoutes.terms);
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(AppRoutes.privacy);

    _syncInitialState();
  }

  @override
  void didUpdateWidget(covariant SignInScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialState != oldWidget.initialState) {
      _syncInitialState();
    }
  }

  void _syncInitialState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final SignInNotifier notifier = ref.read(signInProvider.notifier);
      if (widget.initialState == 'loading') {
        notifier.setLoading();
      } else if (widget.initialState == 'error') {
        notifier.setError();
      } else if (widget.initialState == 'idle') {
        notifier.reset();
      }
    });
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  /// The last of the first steps leads to the Pro screen, once.
  String get _next =>
      ref.read(firstRunProvider).signInHandled ||
          ref.read(guideProvider).isProStartShown
      ? AppRoutes.home
      : AppRoutes.proStart;

  Future<void> _handleGoogleSignIn() async {
    final String next = _next;
    final bool signedIn = await ref.read(signInProvider.notifier).signIn();
    if (!mounted || !signedIn) return;
    context.go(next);
  }

  void _handleSkip() {
    final String next = _next;
    ref.read(signInProvider.notifier).skip();
    context.go(next);
  }

  @override
  Widget build(BuildContext context) {
    final ConnectionStatus conn = ref.watch(connectionStatusProvider);
    final SignInUiState uiState = ref.watch(signInProvider);
    final Color canvasBg = Theme.of(context).scaffoldBackgroundColor;
    final bool isLoading = uiState == SignInUiState.loading;
    final bool isError = uiState == SignInUiState.error;

    if (conn == ConnectionStatus.offline) {
      return Scaffold(
        backgroundColor: canvasBg,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: NoInternetView(
                  onRetry: ref.read(connectionStatusProvider.notifier).recheck,
                ),
              ),
              // Signing in is optional, so being offline must not block Home.
              TextActionButton(label: 'Skip for now', onPressed: _handleSkip),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: canvasBg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xxl,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                child: Column(
                  children: <Widget>[
                    const AppLogo(size: 72),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Back Up Your Scans to Your Google Drive',
                      style: AppTypography.headlineLg.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sign in to sync across devices and restore anytime. Your files are saved only in your own Google Drive.',
                      style: AppTypography.bodyMd.copyWith(
                        color: context.mutedText,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const Row(
                      children: <Widget>[
                        Expanded(
                          child: SignInTrustBadge(
                            icon: Symbols.lock_rounded,
                            label: 'Private',
                          ),
                        ),
                        Expanded(
                          child: SignInTrustBadge(
                            icon: Symbols.cloud_done_rounded,
                            label: 'Your Drive',
                          ),
                        ),
                        Expanded(
                          child: SignInTrustBadge(
                            icon: Symbols.verified_user_rounded,
                            label: 'No ad tracking',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.sm,
                AppSpacing.screenMargin,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (isError) ...<Widget>[
                    const InfoBanner(
                      title: 'Unable to sign in',
                      subtitle:
                          'Sign-in failed. Check your connection and try again.',
                      icon: Icon(Symbols.wifi_off_rounded),
                      isDestructive: true,
                      subtitleMaxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  GoogleSignInButton(
                    isLoading: isLoading,
                    isError: isError,
                    onPressed: isLoading ? null : _handleGoogleSignIn,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: TextActionButton(
                      label: 'Skip for now',
                      onPressed: isLoading ? null : _handleSkip,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text.rich(
                    TextSpan(
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                      children: <InlineSpan>[
                        const TextSpan(text: 'By continuing you agree to our '),
                        TextSpan(
                          text: 'Terms of Service',
                          style: AppTypography.bodySm.copyWith(
                            color: context.docColors.link,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: _termsRecognizer,
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: AppTypography.bodySm.copyWith(
                            color: context.docColors.link,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: _privacyRecognizer,
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
