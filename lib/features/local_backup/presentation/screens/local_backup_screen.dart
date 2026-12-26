import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/dialogs/low_storage_dialog.dart';
import '../../../../core/widgets/dialogs/radio_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../pdf_tools/domain/tool_job.dart';
import '../../../pdf_tools/presentation/dialogs/simulated_job_dialog.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../system_states/domain/storage_check.dart';
import '../../application/local_backup_providers.dart';
import '../../domain/local_backup_rules.dart';
import '../widgets/local_backup_card.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';

class LocalBackupScreen extends ConsumerWidget {
  const LocalBackupScreen({super.key});

  Future<void> _pickFrequency(BuildContext context, WidgetRef ref) async {
    final LocalAutoBackupFrequency current = ref
        .read(localBackupSettingsProvider)
        .autoFrequency;
    final LocalAutoBackupFrequency? chosen =
        await RadioDialog.show<LocalAutoBackupFrequency>(
          context: context,
          title: 'Auto backup',
          initialValue: current,
          options: LocalAutoBackupFrequency.values,
          optionLabels: <LocalAutoBackupFrequency, String>{
            for (final LocalAutoBackupFrequency f
                in LocalAutoBackupFrequency.values)
              f: f.label,
          },
        );
    if (chosen != null) {
      ref.read(localBackupSettingsProvider.notifier).setFrequency(chosen);
    }
  }

  Future<void> _pickKeepCount(BuildContext context, WidgetRef ref) async {
    final int current = ref.read(localBackupSettingsProvider).keepCount;
    final int? chosen = await RadioDialog.show<int>(
      context: context,
      title: 'Keep last',
      initialValue: current,
      options: kLocalBackupKeepOptions,
      optionLabels: <int, String>{
        for (final int n in kLocalBackupKeepOptions) n: '$n backups',
      },
    );
    if (chosen != null) {
      ref.read(localBackupSettingsProvider.notifier).setKeepCount(chosen);
    }
  }

  Future<void> _runBackupNow(BuildContext context, WidgetRef ref) async {
    final ({LocalBackup created, List<LocalBackup> pruned}) outcome = ref
        .read(localBackupsProvider.notifier)
        .createBackup();
    final int prunedCount = outcome.pruned.length;
    await SimulatedJobDialog.run(
      context,
      ref,
      label: 'Creating local backup...',
      screenTitle: 'Local Backup',
      pageCount: outcome.created.documentCount.clamp(1, 30),
      result: ToolResult(
        title: 'Backup created',
        fileNames: <String>[outcome.created.fileName],
        sizeLabel: '${outcome.created.sizeMb.toStringAsFixed(1)} MB',
        pageCount: outcome.created.documentCount,
        locationLabel: 'Doc Scanner / Backups',
        extraLine: prunedCount > 0
            ? 'Removed $prunedCount older backup${prunedCount == 1 ? '' : 's'}'
            : null,
      ),
    );
  }

  Future<void> _restoreBackup(
    BuildContext context,
    WidgetRef ref,
    LocalBackup backup,
  ) async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Restore this backup?',
      message:
          'Missing documents are added. Your current documents are not deleted.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Restore',
      isDestructive: false,
    );
    if (confirmed != true || !context.mounted) return;

    final double? freeMb = ref.read(effectiveFreeMbProvider);
    if (!canRestoreBackup(backup, freeMb)) {
      await LowStorageDialog.show(
        context,
        shortfall: shortfallMb(backup.sizeMb, freeMb),
      );
      return;
    }

    await SimulatedJobDialog.run(
      context,
      ref,
      label: 'Restoring backup...',
      screenTitle: 'Local Backup',
      pageCount: backup.documentCount.clamp(1, 30),
      result: ToolResult(
        title: 'Backup restored',
        fileNames: <String>[backup.fileName],
        sizeLabel: '${backup.sizeMb.toStringAsFixed(1)} MB',
        pageCount: backup.documentCount,
        locationLabel: 'Doc Scanner / Library',
      ),
    );
  }

  Future<void> _deleteBackup(
    BuildContext context,
    WidgetRef ref,
    LocalBackup backup,
  ) async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Delete backup?',
      message: '${backup.fileName} will be deleted from this device.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      ref.read(localBackupsProvider.notifier).deleteBackup(backup.id);
      showAppSnackbar(context: context, message: 'Backup deleted');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<LocalBackup> backups = ref.watch(localBackupsProvider);
    final LocalBackupSettings settings = ref.watch(localBackupSettingsProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(large: true, title: 'Local Backup'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  LocalBackupStatusCard(
                    lastBackupLabel: backups.isNotEmpty
                        ? ref
                              .watch(appDateFormatterProvider)
                              .event(
                                backups.first.createdAt,
                                now: ref.watch(libraryClockProvider)(),
                                fallback: backups.first.createdLabel,
                              )
                        : null,
                    onBackupNow: () => _runBackupNow(context, ref),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InfoBanner(
                    icon: const Icon(Symbols.warning_amber_rounded),
                    title: 'Device-only storage',
                    subtitle:
                        'Local backups stay on this device. If you lose or reset the phone they are lost too. Turn on Google Drive backup for protection.',
                    isWarning: true,
                    subtitleMaxLines: 8,
                    actionLabel: 'Set up Drive backup',
                    onActionPressed: () => context.push(AppRoutes.backup),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SettingsSection(
                    isInset: false,
                    title: 'Schedule & Retention',
                    children: <Widget>[
                      SettingsTile(
                        title: 'Auto backup',
                        subtitle:
                            settings.autoFrequency ==
                                LocalAutoBackupFrequency.off
                            ? 'Back up manually whenever you choose'
                            : 'Runs only while the app is open until background backup is added',
                        valueText: settings.autoFrequency.label,
                        icon: const Icon(Symbols.schedule_rounded),
                        onTap: () => _pickFrequency(context, ref),
                      ),
                      SettingsTile(
                        title: 'Keep last',
                        subtitle: 'Older backups are removed automatically',
                        valueText: '${settings.keepCount} backups',
                        icon: const Icon(Symbols.layers_rounded),
                        onTap: () => _pickKeepCount(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Saved Backups (${backups.length})',
                    style: AppTypography.headlineSm.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (backups.isEmpty)
                    const EmptyState(
                      primaryIcon: Symbols.inventory_2_rounded,
                      title: 'No local backups yet',
                      description:
                          'Create a backup to save your documents locally.',
                      showScanHints: false,
                    )
                  else
                    for (final LocalBackup b in backups) ...<Widget>[
                      LocalBackupTile(
                        backup: b,
                        onRestore: () => _restoreBackup(context, ref, b),
                        onShare: () =>
                            showStubNotice(context, StubKind.share, 'Share'),
                        onDelete: () => _deleteBackup(context, ref, b),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
