import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../application/app_lock_providers.dart';

/// Recovery bottom sheet shown when the user taps "Forgot PIN?".
class ForgotPinSheet extends ConsumerWidget {
  const ForgotPinSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show<void>(
      context: context,
      child: const ForgotPinSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isSignedIn = ref.watch(drawerUserProvider) != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Forgot your PIN?',
          style: AppTypography.headlineSm.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (isSignedIn) ...<Widget>[
          Text(
            "Your PIN is stored only on this device, so we can't reset it. If you're signed in with Google, you can confirm your account to turn app lock off.",
            style: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Confirm with Google',
                  onPressed: () async {
                    await ref
                        .read(appLockSettingsProvider.notifier)
                        .turnOff(clearPin: true);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      showAppSnackbar(
                        context: context,
                        message: 'App lock turned off',
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ] else ...<Widget>[
          const InfoBanner(
            icon: Icon(Symbols.warning_rounded),
            isWarning: true,
            title: 'Not signed in',
            subtitle:
                "You aren't signed in. The only way to remove app lock is to reinstall the app, which deletes documents that aren't backed up.",
            subtitleMaxLines: 4,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Close',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ],
    );
  }
}
