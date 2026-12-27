import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../domain/saved_document.dart';
import 'document_details_sheet.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';
import '../../../library/domain/document_details.dart';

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
    return AppBottomSheet(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.docColors.surfaceSubdued,
                    borderRadius: AppRadii.roundedTile,
                  ),
                  child: Icon(
                    Symbols.description_rounded,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        document.title,
                        style: AppTypography.headlineMd.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${document.pageCount} Pages • ${documentSizeText(document.sizeMb, measured: document.scannedAt != null)} • ${ref.watch(appDateFormatterProvider).event(document.scannedAt, now: ref.watch(libraryClockProvider)(), fallback: document.scannedLabel)}',
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SheetOptionTile(
              icon: Symbols.edit_rounded,
              label: 'Rename Document',
              onTap: onRename,
            ),
            SheetOptionTile(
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
            SheetOptionTile(
              icon: document.isFavorite
                  ? Symbols.star_rounded
                  : Symbols.star_outline_rounded,
              iconColor: document.isFavorite ? context.docColors.gold : null,
              label: document.isFavorite
                  ? 'Remove from Favorites'
                  : 'Add to Favorites',
              onTap: onFavoriteToggle,
            ),
            SheetOptionTile(
              icon: Symbols.auto_stories_rounded,
              label: 'Manual Adjust / Reorder Pages',
              onTap: () {
                Navigator.of(context).pop();
                context.push('${AppRoutes.arrangePages}?id=${document.id}');
              },
            ),
            SheetOptionTile(
              icon: Symbols.image_rounded,
              label: 'Image To (JPEG / PNG)',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                ExportSheet.openForDocument(
                  nav.context,
                  ref,
                  ids: <String>[document.id],
                  title: document.title,
                  pageCount: document.pageCount,
                  format: ExportFormat.jpg,
                );
              },
            ),
            SheetOptionTile(
              icon: Symbols.info_rounded,
              label: 'Document Details & Info',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                DocumentDetailsSheet.show(nav.context, ref, document);
              },
            ),
            SheetOptionTile(
              icon: Symbols.delete_rounded,
              isDestructive: true,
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
