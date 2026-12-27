import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/saved_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_document.dart';
import '../../../home/application/library_store.dart';
import '../../../library/presentation/sheets/document_details_sheet.dart';
import '../../../library/domain/document_details.dart';

/// Modal bottom sheet showing complete document metadata and file properties.
class DocumentDetailsSheet extends StatelessWidget {
  const DocumentDetailsSheet({super.key, required this.document});

  final SavedDocument document;

  /// Opens the library details when [document] is stored, otherwise this sheet
  /// with what the open viewer knows.
  static Future<void> show(
    BuildContext context,
    WidgetRef ref,
    SavedDocument document,
  ) {
    for (final ScanDocument stored
        in ref.read(libraryStoreProvider).documents) {
      if (stored.id == document.id) {
        return LibraryDocumentDetailsSheet.show(context, document: stored);
      }
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DocumentDetailsSheet(document: document),
    );
  }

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
              value: documentSizeText(
                document.sizeMb,
                measured: document.scannedAt != null,
              ),
              icon: Symbols.analytics_rounded,
            ),
            _DetailTile(
              label: 'Folder Location',
              value: document.folderName,
              icon: Symbols.folder_rounded,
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
