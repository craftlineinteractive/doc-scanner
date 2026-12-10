import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/application/sign_in_provider.dart';
import '../../../auth/presentation/widgets/sign_in_components.dart';
import '../../../onboarding/presentation/widgets/illustrations/onboarding_backup_illustration.dart';

/// Signed-out gate shown on [BackupSyncScreen] when no Google account is linked.
class BackupSignedOutGate extends ConsumerWidget {
  const BackupSignedOutGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SignInUiState signInState = ref.watch(signInProvider);
    final bool isLoading = signInState == SignInUiState.loading;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const SizedBox(
                width: 180,
                height: 180,
                child: FittedBox(child: OnboardingBackupIllustration()),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Back up to your Google Drive',
                style: AppTypography.headlineLg.copyWith(color: onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Sign in to back up and restore your scans. '
                'Your files stay in your own Drive.',
                style: AppTypography.bodyMd.copyWith(color: muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              GoogleSignInButton(
                isLoading: isLoading,
                isError: false,
                onPressed: isLoading
                    ? null
                    : () {
                        ref.read(signInProvider.notifier).signIn();
                      },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Symbols.lock_rounded, size: 16, color: muted),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Stored privately in your own Google Drive app folder',
                      style: AppTypography.bodySm.copyWith(color: muted),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
