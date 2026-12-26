import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/saved_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';

/// Modal bottom sheet showing complete document metadata and file properties.
class DocumentDetailsSheet extends StatelessWidget {
  const DocumentDetailsSheet({super.key, required this.document});

  final SavedDocument document;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Document Details',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _DetailTile(
              label: 'Document Title',
              value: document.title,
              icon: Symbols.title_rounded,
            ),
            _DetailTile(
              label: 'Pages Count',
              value: '${document.pageCount} Pages',
              icon: Symbols.file_copy_rounded,
            ),
            _DetailTile(
              label: 'Estimated Size',
              value: '${document.sizeMb.toStringAsFixed(1)} MB',
              icon: Symbols.analytics_rounded,
            ),
            _DetailTile(
              label: 'Folder Location',
              value: document.folderName,
              icon: Symbols.folder_rounded,
            ),
            _DetailTile(
              label: 'Resolution',
              value: '${document.dpi} DPI (High Quality)',
              icon: Symbols.high_quality_rounded,
            ),
            _DetailTile(
              label: 'Storage Path',
              value: document.storagePath,
              icon: Symbols.sd_card_rounded,
            ),
            _DetailTile(
              label: 'Cloud Status',
              value: document.isSynced
                  ? 'Synced to Cloud'
                  : 'Device Local Only',
              icon: Symbols.cloud_done_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: muted),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: AppTypography.bodySm.copyWith(color: muted)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.rowTitle.copyWith(color: onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
