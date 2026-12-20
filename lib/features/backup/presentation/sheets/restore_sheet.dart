import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/dialogs/low_storage_dialog.dart';
import '../../../../core/widgets/feedback/no_internet_view.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../system_states/domain/connectivity_status.dart';
import '../../../system_states/domain/storage_check.dart';
import '../../application/backup_controller.dart';
import '../../domain/backup_snapshot.dart';
import '../dialogs/restore_progress_dialog.dart';

/// Bottom sheet letting the user choose a Google Drive backup snapshot to restore.
class RestoreSheet extends ConsumerStatefulWidget {
  const RestoreSheet({super.key, this.snapshotsOverride});

  final List<BackupSnapshot>? snapshotsOverride;

  /// Opens [RestoreSheet] using the standard [AppBottomSheet] chrome.
  static Future<void> show(
    BuildContext context, {
    List<BackupSnapshot>? snapshotsOverride,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppBottomSheet(
        title: 'Restore from Drive',
        onClose: () => Navigator.of(context).pop(),
        child: RestoreSheet(snapshotsOverride: snapshotsOverride),
      ),
    );
  }

  @override
  ConsumerState<RestoreSheet> createState() => _RestoreSheetState();
}

class _RestoreSheetState extends ConsumerState<RestoreSheet> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final ConnectionStatus conn = ref.watch(connectionStatusProvider);
    if (conn == ConnectionStatus.offline) {
      return NoInternetView(
        onRetry: () async {
          ref.invalidate(connectionStatusProvider);
        },
      );
    }

    final List<BackupSnapshot> snapshots =
        widget.snapshotsOverride ??
        ref.read(backupControllerProvider.notifier).availableSnapshots();
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (snapshots.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(height: AppSpacing.md),
          Icon(Symbols.cloud_off_rounded, size: 40, color: muted),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No backups found',
            style: AppTypography.bodyMd.copyWith(color: muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          SecondaryButton(
            label: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    final String effectiveId = _selectedId ?? snapshots.first.id;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final BackupSnapshot snap in snapshots)
            RadioTile<String>(
              value: snap.id,
              groupValue: effectiveId,
              title: snap.deviceName,
              subtitle:
                  '${snap.dateLabel} • ${snap.sizeLabel} • '
                  '${snap.documentCount} documents',
              onChanged: (String? value) {
                if (value != null) {
                  setState(() => _selectedId = value);
                }
              },
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Symbols.info_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  "Restoring adds missing documents and won't delete your current ones.",
                  style: AppTypography.bodySm.copyWith(color: muted),
                ),
              ),
            ],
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
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PrimaryButton(
                  label: 'Restore',
                  onPressed: () {
                    final BackupSnapshot chosen = snapshots.firstWhere(
                      (BackupSnapshot s) => s.id == effectiveId,
                      orElse: () => snapshots.first,
                    );
                    final double requiredMb =
                        double.tryParse(chosen.sizeLabel.split(' ').first) ??
                        150.0;
                    final double? freeMb = ref.read(effectiveFreeMbProvider);
                    final NavigatorState nav = Navigator.of(context);
                    if (!hasEnoughSpace(requiredMb, freeMb)) {
                      nav.pop();
                      LowStorageDialog.show(
                        nav.context,
                        shortfall: shortfallMb(requiredMb, freeMb),
                      );
                      return;
                    }
                    nav.pop();
                    ref
                        .read(backupControllerProvider.notifier)
                        .restore(effectiveId);
                    RestoreProgressDialog.show(nav.context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
