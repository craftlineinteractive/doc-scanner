import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../application/account_providers.dart';
import '../../domain/account_rules.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Sign out?',
      message:
          'Your documents stay on this device. Sign in again to back up and restore.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Sign out',
      isDestructive: false,
    );
    if (confirmed == true && context.mounted) {
      await ref.read(accountRepositoryProvider).signOut();
      ref.read(drawerUserProvider.notifier).signOut();
      if (context.mounted) {
        showAppSnackbar(context: context, message: 'Signed out');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AccountUser? user = ref.watch(accountUserProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(title: 'Account'),
            Expanded(
              child: user == null
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: AppRadii.roundedCard,
                            border: Border.all(color: doc.hairline),
                            boxShadow: AppShadows.level1,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: doc.primaryTint,
                                child: Icon(
                                  Symbols.account_circle_rounded,
                                  size: 36,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                "You're not signed in",
                                textAlign: TextAlign.center,
                                style: AppTypography.headlineMd.copyWith(
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Sign in to back up your scans to your own Google Drive.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMd.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              PrimaryButton(
                                label: 'Continue with Google',
                                onPressed: () =>
                                    context.push(AppRoutes.signIn),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: AppRadii.roundedCard,
                            border: Border.all(color: doc.hairline),
                            boxShadow: AppShadows.level1,
                          ),
                          child: Row(
                            children: <Widget>[
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: doc.primaryTint,
                                child: Text(
                                  user.name.isNotEmpty
                                      ? user.name[0].toUpperCase()
                                      : 'D',
                                  style: AppTypography.headlineMd.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      user.name,
                                      style: AppTypography.headlineSm.copyWith(
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      user.email,
                                      style: AppTypography.bodyMd.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(
                                label: user.plan.label,
                                variant: user.plan == AccountPlan.pro
                                    ? StatusChipVariant.warning
                                    : StatusChipVariant.neutral,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SettingsSection(
                          title: 'Subscription & Backup',
                          children: <Widget>[
                            SettingsTile(
                              title: 'Manage subscription',
                              icon: const Icon(Symbols.workspace_premium_rounded),
                              onTap: () => showStubNotice(
                                context,
                                StubKind.billing,
                                'Opening Google Play subscriptions',
                              ),
                            ),
                            SettingsTile(
                              title: 'Backup and Sync',
                              icon: const Icon(Symbols.cloud_sync_rounded),
                              onTap: () => context.push(AppRoutes.backup),
                            ),
                            SettingsTile(
                              title: 'Sign out',
                              icon: const Icon(Symbols.logout_rounded),
                              onTap: () => _confirmSignOut(context, ref),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SettingsSection(
                          title: 'Danger zone',
                          children: <Widget>[
                            SettingsTile(
                              title: 'Delete account',
                              subtitle:
                                  'Permanently remove your account and subscription record',
                              isDestructive: true,
                              icon: Icon(
                                Symbols.delete_forever_rounded,
                                color: doc.destructive,
                              ),
                              onTap: () =>
                                  context.push(AppRoutes.deleteAccount),
                            ),
                          ],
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
