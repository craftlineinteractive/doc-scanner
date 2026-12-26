import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../domain/local_backup_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';

class LocalBackupStatusCard extends StatelessWidget {
  const LocalBackupStatusCard({
    super.key,
    required this.lastBackupLabel,
    required this.onBackupNow,
  });

  final String? lastBackupLabel;
  final VoidCallback onBackupNow;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 22,
                backgroundColor: doc.surfaceSubdued,
                child: Icon(Symbols.folder_zip_rounded, color: colors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      lastBackupLabel != null
                          ? 'Last backup: $lastBackupLabel'
                          : 'No local backups yet',
                      style: AppTypography.headlineSm.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'On this device · Doc Scanner / Backups',
                      style: AppTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(label: 'Back up now', onPressed: onBackupNow),
        ],
      ),
    );
  }
}

class LocalBackupTile extends ConsumerWidget {
  const LocalBackupTile({
    super.key,
    required this.backup,
    required this.onRestore,
    required this.onShare,
    required this.onDelete,
  });

  final LocalBackup backup;
  final VoidCallback onRestore;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String created = ref
        .watch(appDateFormatterProvider)
        .event(
          backup.createdAt,
          now: ref.watch(libraryClockProvider)(),
          fallback: backup.createdLabel,
        );
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 20,
            backgroundColor: doc.surfaceSubdued,
            child: Icon(
              Symbols.inventory_2_rounded,
              size: 20,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  backup.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headlineSm.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      '$created · ${backup.sizeMb.toStringAsFixed(1)} MB · ${backup.documentCount} docs',
                      style: AppTypography.bodySm.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (backup.isAuto)
                      const StatusChip(
                        label: 'Auto',
                        variant: StatusChipVariant.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Backup options',
            onSelected: (String value) {
              if (value == 'restore') onRestore();
              if (value == 'share') onShare();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'restore',
                child: Text('Restore'),
              ),
              const PopupMenuItem<String>(
                value: 'share',
                child: Text('Share file'),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: doc.destructive)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
