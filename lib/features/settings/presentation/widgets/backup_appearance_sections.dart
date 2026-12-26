import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../backup/application/backup_controller.dart';
import '../../../backup/domain/backup_status.dart';
import '../../../local_backup/application/local_backup_providers.dart';
import '../../../themes/application/theme_providers.dart';
import '../../application/settings_provider.dart';
import '../../domain/app_settings.dart';
import '../dialogs/date_format_dialog.dart';
import '../dialogs/recent_count_dialog.dart';
import '../dialogs/theme_select_dialog.dart';
import '../../../../core/widgets/inputs/app_switch.dart';

/// Renders BACKUP & SYNC and APPEARANCE & HOME settings sections.
class BackupAppearanceSections extends ConsumerWidget {
  const BackupAppearanceSections({super.key, required this.onShowHintToast});

  final VoidCallback onShowHintToast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsNotifier notifier = ref.read(settingsProvider.notifier);
    final BackupState backupState = ref.watch(backupControllerProvider);
    final String activeThemeName = ref.watch(accentPresetProvider).name;
    final bool isCloudOn =
        settings.cloudSyncOn ||
        backupState is BackupRunning ||
        backupState is BackupComplete ||
        backupState is BackupPaused;

    return Column(
      children: <Widget>[
        SettingsSection(
          title: 'Backup & sync',
          children: <Widget>[
            SettingsTile(
              title: 'Auto Local Backup and Restore',
              subtitle: 'Protect your data from accidental loss',
              icon: const Icon(Symbols.shield_rounded),
              valueText: ref
                  .watch(localBackupSettingsProvider)
                  .autoFrequency
                  .label,
              onTap: () => context.push(AppRoutes.localBackup),
            ),
            SettingsTile(
              title: 'Cloud Sync',
              subtitle: 'Back up documents to Google Drive',
              icon: const Icon(Symbols.cloud_sync_rounded),
              valueText: isCloudOn ? 'On' : 'Off',
              onTap: () => context.push(AppRoutes.backup),
            ),
          ],
        ),
        SettingsSection(
          title: 'Appearance & home',
          children: <Widget>[
            SettingsTile(
              title: 'Theme',
              subtitle: 'Choose how Doc Scanner looks',
              icon: const Icon(Symbols.light_mode_rounded),
              valueText: settings.themeChoice.label,
              onTap: () async {
                final ThemeChoice? choice = await ThemeSelectDialog.show(
                  context,
                  settings.themeChoice,
                );
                if (choice != null) {
                  notifier.setThemeChoice(choice);
                }
              },
            ),
            SettingsTile(
              title: 'Accent Theme',
              subtitle: 'Choose colours and AMOLED',
              icon: const Icon(Symbols.palette_rounded),
              valueText: activeThemeName,
              onTap: () => context.push(AppRoutes.themes),
            ),
            SettingsTile(
              title: 'Date and Time Format',
              subtitle: 'Used for folders, documents and images',
              icon: const Icon(Symbols.calendar_today_rounded),
              valueText: settings.dateTimeFormat.label,
              onTap: () async {
                final SettingsDateTimeFormat? format =
                    await DateFormatDialog.show(
                      context,
                      settings.dateTimeFormat,
                    );
                if (format != null) {
                  notifier.setDateTimeFormat(format);
                }
              },
            ),
            SettingsTile(
              title: 'Tools Shortcut',
              subtitle: 'Show tools on home screen',
              icon: const Icon(Symbols.widgets_rounded),
              onTap: () => notifier.setToolsShortcut(!settings.toolsShortcut),
              trailing: PillSwitch(
                value: settings.toolsShortcut,
                onChanged: notifier.setToolsShortcut,
              ),
            ),
            SettingsTile(
              title: 'Tags',
              subtitle: 'Show tags on home screen',
              icon: const Icon(Symbols.label_rounded),
              onTap: () => notifier.setTags(!settings.tags),
              trailing: PillSwitch(
                value: settings.tags,
                onChanged: notifier.setTags,
              ),
            ),
            SettingsTile(
              title: 'Favourite Documents',
              subtitle: 'Show favourites on home screen',
              icon: const Icon(Symbols.favorite_rounded),
              isEnabled: settings.tags,
              onDisabledTap: onShowHintToast,
              onTap: settings.tags
                  ? () => notifier.setFavouriteDocuments(
                      !settings.favouriteDocuments,
                    )
                  : onShowHintToast,
              trailing: IgnorePointer(
                ignoring: !settings.tags,
                child: PillSwitch(
                  value: settings.favouriteDocuments,
                  onChanged: settings.tags
                      ? notifier.setFavouriteDocuments
                      : null,
                ),
              ),
            ),
            SettingsTile(
              title: 'Recent Documents',
              subtitle: 'Show recent documents on home screen',
              icon: const Icon(Symbols.history_rounded),
              onTap: () =>
                  notifier.setRecentDocuments(!settings.recentDocuments),
              trailing: PillSwitch(
                value: settings.recentDocuments,
                onChanged: notifier.setRecentDocuments,
              ),
            ),
            SettingsTile(
              title: 'Recent Documents on Home',
              subtitle: 'How many to show',
              icon: const Icon(Symbols.view_list_rounded),
              valueText: settings.recentOnHomeCount.toString(),
              onTap: () async {
                final int? count = await RecentCountDialog.show(
                  context,
                  settings.recentOnHomeCount,
                );
                if (count != null) {
                  notifier.setRecentOnHomeCount(count);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}
