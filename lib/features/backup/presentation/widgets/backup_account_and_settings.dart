import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../drawer/domain/drawer_user.dart';
import '../../domain/backup_settings.dart';
import '../../domain/backup_status.dart';

/// Google Drive account header card displayed when signed in.
class BackupAccountCard extends StatelessWidget {
  const BackupAccountCard({
    super.key,
    required this.user,
    required this.onChangeAccountTap,
    this.onAccountTap,
  });

  final DrawerUser user;
  final VoidCallback onChangeAccountTap;
  final VoidCallback? onAccountTap;

  String _initials(String name) {
    final List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
        boxShadow: isDark ? null : AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: onAccountTap,
            borderRadius: AppRadii.roundedMd,
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: docColors.primaryTint,
                  child: Text(
                    _initials(user.name),
                  style: AppTypography.headlineSm.copyWith(
                    color: Theme.of(context).colorScheme.primary,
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
                        color: onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      user.email,
                      style: AppTypography.bodySm.copyWith(color: muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onChangeAccountTap,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: Text(
                'Change account',
                style: AppTypography.labelMd.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Summary metadata card + Wi-Fi/Auto-backup settings section.
class BackupInfoAndSettings extends StatelessWidget {
  const BackupInfoAndSettings({
    super.key,
    required this.state,
    required this.settings,
    required this.onToggleWifiOnly,
    required this.onFrequencyTap,
  });

  final BackupState state;
  final BackupSettings settings;
  final ValueChanged<bool> onToggleWifiOnly;
  final VoidCallback onFrequencyTap;

  String _lastBackupValue() {
    return switch (state) {
      BackupComplete(lastBackupLabel: final String label) => label,
      BackupError(
        hasCompletedBackup: true,
        lastBackupLabel: final String label,
      ) =>
        label,
      _ => 'Never',
    };
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: AppRadii.roundedCard,
              border: Border.all(color: docColors.hairline),
              boxShadow: isDark ? null : AppShadows.level1,
            ),
            child: Column(
              children: <Widget>[
                _InfoRow(label: 'Last backup', value: _lastBackupValue()),
                Divider(height: AppSpacing.lg, color: docColors.hairline),
                const _InfoRow(
                  label: 'Location',
                  value: 'Your Google Drive (app data)',
                ),
              ],
            ),
          ),
        ),
        SettingsSection(
          title: 'BACKUP SETTINGS',
          children: <Widget>[
            SettingsTile(
              icon: const Icon(Symbols.wifi_rounded),
              title: 'Back up over Wi-Fi only',
              subtitle: 'Pause uploads when using mobile data',
              onTap: () => onToggleWifiOnly(!settings.wifiOnly),
              trailing: Switch.adaptive(
                value: settings.wifiOnly,
                onChanged: onToggleWifiOnly,
              ),
            ),
            SettingsTile(
              icon: const Icon(Symbols.schedule_rounded),
              title: 'Auto backup',
              subtitle: 'Automatically sync new scans to Drive',
              valueText: settings.frequency.label,
              onTap: onFrequencyTap,
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTypography.bodyMd.copyWith(color: muted)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            style: AppTypography.labelMd.copyWith(color: onSurface),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
