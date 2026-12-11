import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../domain/saved_document.dart';
import 'document_details_sheet.dart';

/// Bottom sheet displaying 7 document actions matching Frame 05.
class DocumentMoreOptionsSheet extends ConsumerWidget {
  const DocumentMoreOptionsSheet({
    super.key,
    required this.document,
    required this.onRename,
    required this.onFavoriteToggle,
  });

  final SavedDocument document;
  final VoidCallback onRename;
  final VoidCallback onFavoriteToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Drag handle
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: docColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: docColors.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Icon(
                        Symbols.description_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          document.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${document.pageCount} Pages • ${document.sizeMb.toStringAsFixed(1)} MB • ${document.scannedLabel}',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: docColors.hairline, height: 1),

            // Action rows
            _ActionRow(
              icon: Symbols.edit_rounded,
              label: 'Rename Document',
              onTap: onRename,
            ),
            _ActionRow(
              icon: Symbols.drive_file_move_rounded,
              label: 'Move to Folder',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'Moved to Folder: Documents',
                );
              },
            ),
            _ActionRow(
              icon: document.isFavorite
                  ? Symbols.star_rounded
                  : Symbols.star_outline_rounded,
              iconColor: document.isFavorite ? AppColors.gold : null,
              label: document.isFavorite
                  ? 'Remove from Favorites'
                  : 'Add to Favorites',
              onTap: onFavoriteToggle,
            ),
            _ActionRow(
              icon: Symbols.auto_stories_rounded,
              label: 'Manual Adjust / Reorder Pages',
              onTap: () {
                Navigator.of(context).pop();
                context.push(AppRoutes.arrangePages);
              },
            ),
            _ActionRow(
              icon: Symbols.image_rounded,
              label: 'Image To (JPEG / PNG)',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                ExportSheet.openForDocument(
                  nav.context,
                  ref,
                  title: document.title,
                  pageCount: document.pageCount,
                  format: ExportFormat.jpg,
                );
              },
            ),
            _ActionRow(
              icon: Symbols.info_rounded,
              label: 'Document Details & Info',
              onTap: () {
                Navigator.of(context).pop();
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (BuildContext ctx) =>
                      DocumentDetailsSheet(document: document),
                );
              },
            ),
            _ActionRow(
              icon: Symbols.delete_rounded,
              iconColor: docColors.destructive,
              labelColor: docColors.destructiveText,
              label: 'Delete Document',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'Document moved to Trash',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: iconColor ?? onSurface),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: labelColor ?? onSurface,
                ),
              ),
            ),
            Icon(
              Symbols.chevron_right_rounded,
              size: 18,
              color: muted,
            ),
          ],
        ),
      ),
    );
  }
}
