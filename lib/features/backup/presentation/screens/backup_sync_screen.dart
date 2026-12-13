import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/connectivity_banner.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../drawer/application/drawer_providers.dart';
import '../../../drawer/domain/drawer_user.dart';
import '../../application/backup_controller.dart';
import '../../application/backup_settings_provider.dart';
import '../../application/restore_controller.dart';
import '../../data/mock_backup_snapshots.dart';
import '../../domain/backup_settings.dart';
import '../../domain/backup_status.dart';
import '../dialogs/restore_progress_dialog.dart';
import '../sheets/auto_backup_frequency_sheet.dart';
import '../sheets/restore_sheet.dart';
import '../widgets/backup_account_and_settings.dart';
import '../widgets/backup_signed_out_gate.dart';
import '../widgets/backup_status_card.dart';

/// Backup and Sync screen rendering signed-out gate, progress, complete,
/// paused, error banners, and Drive sync preferences.
class BackupSyncScreen extends ConsumerStatefulWidget {
  const BackupSyncScreen({
    super.key,
    this.initialState,
    this.onOpenFrequencySheet,
    this.onOpenRestoreSheet,
  });

  /// Optional query state used by gallery entries (`signedOut`, `ready`,
  /// `running`, `paused`, `complete`, `waitingForWifi`, `driveFull`,
  /// `signInExpired`, `unknown`, `restoreSheet`, `restoreProgress`,
  /// `frequencySheet`).
  final String? initialState;

  /// Optional test/gallery overrides for sheet actions.
  final VoidCallback? onOpenFrequencySheet;
  final VoidCallback? onOpenRestoreSheet;

  @override
  ConsumerState<BackupSyncScreen> createState() => _BackupSyncScreenState();
}

class _BackupSyncScreenState extends ConsumerState<BackupSyncScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
    }
  }

  @override
  void didUpdateWidget(covariant BackupSyncScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState &&
        widget.initialState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _dismissHostedModals();
        _applyInitialState();
      });
    }
  }

  void _dismissHostedModals() {
    final ModalRoute<dynamic>? hostRoute = ModalRoute.of(context);
    if (hostRoute != null && !hostRoute.isCurrent) {
      Navigator.of(context).popUntil((Route<dynamic> r) => r == hostRoute);
    }
  }

  void _applyInitialState() {
    if (!mounted) return;
    final BackupController controller = ref.read(
      backupControllerProvider.notifier,
    );

    switch (widget.initialState) {
      case 'signedOut':
        controller.freezeState(const BackupSignedOut());
        break;
      case 'ready':
        controller.freezeState(const BackupNeverBackedUp());
        break;
      case 'running':
        controller.freezeState(
          const BackupRunning(
            progress: 0.78,
            done: 23,
            total: 30,
            overWifi: true,
          ),
        );
        break;
      case 'paused':
        controller.freezeState(
          const BackupPaused(done: 14, total: 30, overWifi: true),
        );
        break;
      case 'complete':
        controller.freezeState(
          const BackupComplete(
            lastBackupLabel: 'Today, 10:42 AM',
            docCount: 42,
            sizeLabel: '420 MB',
          ),
        );
        break;
      case 'waitingForWifi':
        controller.freezeState(
          const BackupError(BackupErrorKind.waitingForWifi),
        );
        break;
      case 'driveFull':
        controller.freezeState(const BackupError(BackupErrorKind.driveFull));
        break;
      case 'signInExpired':
        controller.freezeState(
          const BackupError(BackupErrorKind.signInExpired),
        );
        break;
      case 'unknown':
        controller.freezeState(const BackupError(BackupErrorKind.unknown));
        break;
      case 'restoreSheet':
        controller.freezeState(
          const BackupComplete(
            lastBackupLabel: 'Today, 10:42 AM',
            docCount: 42,
            sizeLabel: '420 MB',
          ),
        );
        RestoreSheet.show(context, snapshotsOverride: mockBackupSnapshots);
        break;
      case 'restoreProgress':
        controller.freezeState(
          const BackupComplete(
            lastBackupLabel: 'Today, 10:42 AM',
            docCount: 42,
            sizeLabel: '420 MB',
          ),
        );
        ref
            .read(restoreControllerProvider.notifier)
            .freezeState(
              const RestoreRunning(
                snapshotId: 'snap_pixel8_oct10',
                done: 12,
                total: 42,
              ),
            );
        RestoreProgressDialog.show(context);
        break;
      case 'frequencySheet':
        controller.freezeState(const BackupNeverBackedUp());
        AutoBackupFrequencySheet.show(context);
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final DrawerUser? user = ref.watch(drawerUserProvider);
    final BackupState state = ref.watch(backupControllerProvider);
    final BackupSettings settings = ref.watch(backupSettingsProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(title: 'Backup and Sync'),
            const ConnectivityBanner(),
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
                                onAccountTap: () =>
                                    context.push(AppRoutes.account),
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
                                    widget.onOpenRestoreSheet ??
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
                              widget.onOpenFrequencySheet ??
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
