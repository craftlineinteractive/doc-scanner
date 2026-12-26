import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/app_version_info.dart';
import '../../../../core/constants/app_config.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../../drawer/domain/drawer_user.dart';
import '../../../storage/application/storage_providers.dart';
import '../../../storage/domain/storage_usage.dart';
import '../../application/settings_provider.dart';
import '../../application/settings_sub_providers.dart';
import '../../domain/app_settings.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/app_switch.dart';

/// Renders APP, ABOUT settings sections and the application version caption.
class AppAboutSections extends ConsumerWidget {
  const AppAboutSections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final DrawerUser? user = ref.watch(drawerUserProvider);
    final StorageUsage storageUsage = ref.watch(storageUsageProvider);
    final AppVersionInfo version = ref.watch(appVersionProvider);

    return Column(
      children: <Widget>[
        SettingsSection(
          title: 'App',
          children: <Widget>[
            SettingsTile(
              title: 'Account',
              subtitle: user?.email ?? 'Not signed in',
              icon: const Icon(Symbols.account_circle_rounded),
              onTap: () => context.push(AppRoutes.account),
            ),
            SettingsTile(
              title: 'Language',
              subtitle: 'App language',
              icon: const Icon(Symbols.language_rounded),
              valueText: ref.watch(appLanguageProvider).englishName,
              onTap: () => context.push(AppRoutes.appLanguage),
            ),
            SettingsTile(
              title: 'Analytics',
              subtitle: 'Help improve Doc Scanner with anonymous usage data',
              icon: const Icon(Symbols.analytics_rounded),
              onTap: () => notifier.setAnalytics(!settings.analytics),
              trailing: PillSwitch(
                value: settings.analytics,
                onChanged: notifier.setAnalytics,
              ),
            ),
            SettingsTile(
              title: 'Send to Email',
              subtitle: 'Add or delete saved email addresses',
              icon: const Icon(Symbols.mail_rounded),
              valueText: '${ref.watch(savedEmailsProvider).length} saved',
              onTap: () => context.push(AppRoutes.savedEmails),
            ),
            SettingsTile(
              title: 'Enable System Gallery',
              subtitle: 'Use the system gallery as default picker',
              icon: const Icon(Symbols.photo_library_rounded),
              onTap: () => notifier.setEnableSystemGallery(
                !settings.enableSystemGallery,
              ),
              trailing: PillSwitch(
                value: settings.enableSystemGallery,
                onChanged: notifier.setEnableSystemGallery,
              ),
            ),
            SettingsTile(
              title: 'Folder Navigation Path',
              subtitle: 'Show the folder path in the app',
              icon: const Icon(Symbols.folder_open_rounded),
              onTap: () => notifier.setFolderNavigationPath(
                !settings.folderNavigationPath,
              ),
              trailing: PillSwitch(
                value: settings.folderNavigationPath,
                onChanged: notifier.setFolderNavigationPath,
              ),
            ),
            SettingsTile(
              title: 'Reset Settings',
              subtitle: 'Reset all saved settings. Documents are not deleted.',
              icon: const Icon(Symbols.delete_outline_rounded),
              isDestructive: true,
              onTap: () async {
                final bool? confirmed = await ConfirmDialog.show(
                  context: context,
                  title: 'Reset all settings?',
                  message: 'Your documents will not be deleted.',
                  confirmLabel: 'Reset',
                  cancelLabel: 'Cancel',
                  isDestructive: true,
                );
                if (confirmed == true) {
                  final bool done = await notifier.resetSettings();
                  if (done && context.mounted) {
                    showAppSnackbar(
                      context: context,
                      message: 'Settings reset',
                    );
                  }
                }
              },
            ),
          ],
        ),
        SettingsSection(
          title: 'Storage',
          children: <Widget>[
            SettingsTile(
              title: 'Storage',
              subtitle: 'Cache, trash and languages',
              valueText: formatSize(storageUsage.totalMb),
              icon: const Icon(Symbols.storage_rounded),
              onTap: () => context.push(AppRoutes.storage),
            ),
          ],
        ),
        SettingsSection(
          title: 'About',
          children: <Widget>[
            SettingsTile(
              title: 'Send Feedback by Email',
              subtitle: 'Help us improve Doc Scanner',
              icon: const Icon(Symbols.feedback_rounded),
              onTap: () => context.push(AppRoutes.feedback),
            ),
            SettingsTile(
              title: 'Privacy Policy',
              subtitle: 'Read our privacy terms',
              icon: const Icon(Symbols.policy_rounded),
              onTap: () => context.push(AppRoutes.privacy),
            ),
            SettingsTile(
              title: 'Terms of Use',
              subtitle: 'Read our terms of service',
              icon: const Icon(Symbols.description_rounded),
              onTap: () => context.push(AppRoutes.terms),
            ),
            SettingsTile(
              title: 'About Doc Scanner',
              subtitle: 'Version, legal, and open-source licences',
              icon: const Icon(Symbols.info_rounded),
              onTap: () => context.push(AppRoutes.about),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        Center(
          child: Text(
            '${AppConfig.appName} version ${version.versionName}',
            style: AppTypography.labelMd.copyWith(
              color: context.mutedText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
