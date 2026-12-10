import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../domain/backup_status.dart';

/// Main status & action card on [BackupSyncScreen] reflecting [state].
class BackupStatusCard extends StatelessWidget {
  const BackupStatusCard({
    super.key,
    required this.state,
    required this.onStartBackup,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    required this.onRestoreFromDrive,
  });

  final BackupState state;
  final VoidCallback onStartBackup;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;
  final VoidCallback onRestoreFromDrive;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
        boxShadow: isDark ? null : AppShadows.level1,
      ),
      child: switch (state) {
        BackupSignedOut() => const SizedBox.shrink(),
        BackupNeverBackedUp(
          docCount: final int docs,
          sizeLabel: final String sz,
        ) =>
          _ReadyContent(
            docCount: docs,
            sizeLabel: sz,
            onStartBackup: onStartBackup,
          ),
        BackupError(
          docCount: final int docs,
          sizeLabel: final String sz,
          hasCompletedBackup: true,
          lastBackupLabel: final String lastLabel,
        ) =>
          _CompleteContent(
            lastBackupLabel: lastLabel,
            docCount: docs,
            sizeLabel: sz,
            onBackupAgain: onStartBackup,
            onRestoreFromDrive: onRestoreFromDrive,
          ),
        BackupError(docCount: final int docs, sizeLabel: final String sz) =>
          _ReadyContent(
            docCount: docs,
            sizeLabel: sz,
            onStartBackup: onStartBackup,
          ),
        BackupRunning(
          progress: final double progress,
          done: final int done,
          total: final int total,
          overWifi: final bool overWifi,
        ) =>
          _RunningContent(
            progress: progress,
            percent: (progress * 100).round().clamp(0, 100),
            done: done,
            total: total,
            overWifi: overWifi,
            onPause: onPause,
            onCancel: onCancel,
          ),
        BackupPaused(
          progress: final double progress,
          done: final int done,
          total: final int total,
          overWifi: final bool overWifi,
        ) =>
          _PausedContent(
            progress: progress,
            done: done,
            total: total,
            overWifi: overWifi,
            onResume: onResume,
            onCancel: onCancel,
          ),
        BackupComplete(
          lastBackupLabel: final String lastLabel,
          docCount: final int docs,
          sizeLabel: final String sz,
        ) =>
          _CompleteContent(
            lastBackupLabel: lastLabel,
            docCount: docs,
            sizeLabel: sz,
            onBackupAgain: onStartBackup,
            onRestoreFromDrive: onRestoreFromDrive,
          ),
      },
    );
  }
}

class _ReadyContent extends StatelessWidget {
  const _ReadyContent({
    required this.docCount,
    required this.sizeLabel,
    required this.onStartBackup,
  });

  final int docCount;
  final String sizeLabel;
  final VoidCallback onStartBackup;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: docColors.primaryTint,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Symbols.cloud_upload_rounded,
            size: 36,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Not backed up yet',
          style: AppTypography.headlineMd.copyWith(color: onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$docCount documents • $sizeLabel',
          style: AppTypography.bodyMd.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(label: 'Back up now', onPressed: onStartBackup),
      ],
    );
  }
}

class _RunningContent extends StatelessWidget {
  const _RunningContent({
    required this.progress,
    required this.percent,
    required this.done,
    required this.total,
    required this.overWifi,
    required this.onPause,
    required this.onCancel,
  });

  final double progress;
  final int percent;
  final int done;
  final int total;
  final bool overWifi;
  final VoidCallback onPause;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: <Widget>[
        SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 7,
                  backgroundColor: docColors.primaryTint,
                  color: AppColors.primary,
                ),
              ),
              Text(
                '$percent%',
                style: AppTypography.headlineLg.copyWith(color: onSurface),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Backing up $done of $total files',
          style: AppTypography.headlineSm.copyWith(color: onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Keep the app open until the backup finishes',
          style: AppTypography.bodySm.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              overWifi
                  ? Symbols.wifi_rounded
                  : Symbols.signal_cellular_alt_rounded,
              size: 16,
              color: muted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                overWifi
                    ? 'Uploading over Wi-Fi'
                    : 'Uploading over mobile data',
                style: AppTypography.labelMd.copyWith(color: muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: SecondaryButton(label: 'Pause', onPressed: onPause),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SecondaryButton(label: 'Cancel', onPressed: onCancel),
            ),
          ],
        ),
      ],
    );
  }
}

class _PausedContent extends StatelessWidget {
  const _PausedContent({
    required this.progress,
    required this.done,
    required this.total,
    required this.overWifi,
    required this.onResume,
    required this.onCancel,
  });

  final double progress;
  final int done;
  final int total;
  final bool overWifi;
  final VoidCallback onResume;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: <Widget>[
        SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 7,
                  backgroundColor: docColors.categoryAmberTint,
                  color: docColors.categoryAmber,
                ),
              ),
              Icon(
                Symbols.pause_rounded,
                size: 34,
                color: docColors.categoryAmber,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Paused',
          style: AppTypography.headlineMd.copyWith(color: onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$done of $total files uploaded • '
          '${overWifi ? 'Wi-Fi' : 'Mobile data'}',
          style: AppTypography.bodySm.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PrimaryButton(label: 'Resume', onPressed: onResume),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SecondaryButton(label: 'Cancel', onPressed: onCancel),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompleteContent extends StatelessWidget {
  const _CompleteContent({
    required this.lastBackupLabel,
    required this.docCount,
    required this.sizeLabel,
    required this.onBackupAgain,
    required this.onRestoreFromDrive,
  });

  final String lastBackupLabel;
  final int docCount;
  final String sizeLabel;
  final VoidCallback onBackupAgain;
  final VoidCallback onRestoreFromDrive;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: docColors.successTint,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Symbols.check_circle_rounded,
            size: 38,
            color: docColors.success,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Backup complete',
          style: AppTypography.headlineMd.copyWith(color: onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          lastBackupLabel,
          style: AppTypography.bodyMd.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          '$docCount documents • $sizeLabel',
          style: AppTypography.bodySm.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Restore from Drive',
          onPressed: onRestoreFromDrive,
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(label: 'Back up again', onPressed: onBackupAgain),
      ],
    );
  }
}
