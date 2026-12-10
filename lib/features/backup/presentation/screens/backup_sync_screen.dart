import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../../drawer/domain/drawer_user.dart';
import '../../application/backup_controller.dart';
import '../../application/backup_settings_provider.dart';
import '../../domain/backup_settings.dart';
import '../../domain/backup_status.dart';
import '../sheets/auto_backup_frequency_sheet.dart';
import '../sheets/restore_sheet.dart';
import '../widgets/backup_account_and_settings.dart';
import '../widgets/backup_signed_out_gate.dart';
import '../widgets/backup_status_card.dart';

/// Backup and Sync screen rendering signed-out gate, progress, complete,
/// paused, error banners, and Drive sync preferences.
class BackupSyncScreen extends ConsumerWidget {
  const BackupSyncScreen({
    super.key,
    this.onOpenFrequencySheet,
    this.onOpenRestoreSheet,
  });

  /// Optional test/gallery overrides for sheet actions.
  final VoidCallback? onOpenFrequencySheet;
  final VoidCallback? onOpenRestoreSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DrawerUser? user = ref.watch(drawerUserProvider);
    final BackupState state = ref.watch(backupControllerProvider);
    final BackupSettings settings = ref.watch(backupSettingsProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(title: 'Backup and Sync'),
            Expanded(
              child: user == null || state is BackupSignedOut
                  ? const Center(child: BackupSignedOutGate())
                  : ListView(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.sm,
                        bottom: AppSpacing.xl,
                      ),
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenMargin,
                          ),
                          child: Column(
                            children: <Widget>[
                              if (state is BackupError) ...<Widget>[
                                _BackupErrorBanner(
                                  kind: state.kind,
                                  onAction: () => _handleErrorAction(
                                    context,
                                    ref,
                                    state.kind,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              BackupAccountCard(
                                user: user,
                                onChangeAccountTap: () => showAppSnackbar(
                                  context: context,
                                  message:
                                      'Switching Google accounts is coming later',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              BackupStatusCard(
                                state: state,
                                onStartBackup: () => ref
                                    .read(backupControllerProvider.notifier)
                                    .startBackup(),
                                onPause: () => ref
                                    .read(backupControllerProvider.notifier)
                                    .pause(),
                                onResume: () => ref
                                    .read(backupControllerProvider.notifier)
                                    .resume(),
                                onCancel: () =>
                                    _confirmCancelBackup(context, ref),
                                onRestoreFromDrive:
                                    onOpenRestoreSheet ??
                                    () => RestoreSheet.show(context),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                          ),
                        ),
                        BackupInfoAndSettings(
                          state: state,
                          settings: settings,
                          onToggleWifiOnly: (bool value) => ref
                              .read(backupSettingsProvider.notifier)
                              .setWifiOnly(value),
                          onFrequencyTap:
                              onOpenFrequencySheet ??
                              () => AutoBackupFrequencySheet.show(context),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleErrorAction(
    BuildContext context,
    WidgetRef ref,
    BackupErrorKind kind,
  ) {
    switch (kind) {
      case BackupErrorKind.driveFull:
        showAppSnackbar(
          context: context,
          message: 'Managing Drive storage is coming later',
        );
      case BackupErrorKind.waitingForWifi:
      case BackupErrorKind.signInExpired:
      case BackupErrorKind.unknown:
        ref.read(backupControllerProvider.notifier).retryAfterError();
    }
  }

  Future<void> _confirmCancelBackup(BuildContext context, WidgetRef ref) async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Cancel backup?',
      message: 'Your progress so far will not be saved.',
      cancelLabel: 'Keep backing up',
      confirmLabel: 'Cancel backup',
      isDestructive: true,
    );
    if (confirmed == true) {
      ref.read(backupControllerProvider.notifier).cancel();
    }
  }
}

class _BackupErrorBanner extends StatelessWidget {
  const _BackupErrorBanner({required this.kind, required this.onAction});

  final BackupErrorKind kind;
  final VoidCallback onAction;

  IconData get _icon => switch (kind) {
    BackupErrorKind.driveFull => Symbols.cloud_off_rounded,
    BackupErrorKind.waitingForWifi => Symbols.wifi_off_rounded,
    BackupErrorKind.signInExpired => Symbols.account_circle_off_rounded,
    BackupErrorKind.unknown => Symbols.error_outline_rounded,
  };

  String get _subtitle => switch (kind) {
    BackupErrorKind.driveFull =>
      'Free up space in Google Drive to continue backing up scans.',
    BackupErrorKind.waitingForWifi =>
      'Connected to mobile data. Tap below to upload now.',
    BackupErrorKind.signInExpired =>
      'Verify your Google account to resume backing up.',
    BackupErrorKind.unknown =>
      'Could not reach Google Drive. Please try again.',
  };

  @override
  Widget build(BuildContext context) {
    return InfoBanner(
      title: kind.message,
      subtitle: _subtitle,
      subtitleMaxLines: 2,
      isDestructive: !kind.isWarning,
      isWarning: kind.isWarning,
      icon: Icon(_icon),
      actionLabel: kind.actionLabel,
      onActionPressed: onAction,
    );
  }
}
