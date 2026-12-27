import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../export/application/export_controller.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/domain/export_options.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../settings/presentation/sheets/to_email_sheet.dart';
import '../../domain/saved_document.dart';
import 'document_details_sheet.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../library/domain/document_details.dart';

/// Modal action drawer for Multi-Page Manager matching Frame 2.
class PageManagerActionDrawer extends ConsumerWidget {
  const PageManagerActionDrawer({
    super.key,
    required this.document,
    required this.onRenameTap,
    required this.onFavoriteToggle,
    required this.onDeleteDoc,
  });

  final SavedDocument document;
  final VoidCallback onRenameTap;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onDeleteDoc;

  static Future<void> show(
    BuildContext context, {
    required SavedDocument document,
    required VoidCallback onRenameTap,
    required VoidCallback onFavoriteToggle,
    required VoidCallback onDeleteDoc,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => PageManagerActionDrawer(
        document: document,
        onRenameTap: onRenameTap,
        onFavoriteToggle: onFavoriteToggle,
        onDeleteDoc: onDeleteDoc,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: AppBottomSheet(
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
                        '${document.pageCount} Pages • ${documentSizeText(document.sizeMb, measured: document.scannedAt != null)} • PDF Ready',
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconCircleButton(
                  icon: const Icon(Symbols.edit_rounded),
                  onPressed: onRenameTap,
                  size: 40,
                  backgroundColor: docColors.surfaceSubdued,
                  tooltip: 'Quick Rename',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Document Actions Header
                    Text(
                      'Document actions',
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 3x2 Action Matrix
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.0,
                      children: <Widget>[
                        _ActionTile(
                          icon: Symbols.picture_as_pdf_rounded,
                          label: 'PDF / JPG',
                          onTap: () {
                            final NavigatorState nav = Navigator.of(context);
                            nav.pop();
                            ExportSheet.openForDocument(
                              nav.context,
                              ref,
                              ids: <String>[document.id],
                              title: document.title,
                              pageCount: document.pageCount,
                              format: ExportFormat.pdf,
                            );
                          },
                        ),
                        _ActionTile(
                          icon: Symbols.share_rounded,
                          label: 'Share',
                          onTap: () {
                            final NavigatorState nav = Navigator.of(context);
                            nav.pop();
                            ExportSheet.openForDocument(
                              nav.context,
                              ref,
                              ids: <String>[document.id],
                              title: document.title,
                              pageCount: document.pageCount,
                            );
                          },
                        ),
                        _ActionTile(
                          icon: Symbols.mail_rounded,
                          label: 'To Email',
                          onTap: () {
                            final NavigatorState nav = Navigator.of(context);
                            nav.pop();
                            ToEmailSheet.show(
                              nav.context,
                              documentTitle: document.title,
                              sizeMb: document.sizeMb,
                            );
                          },
                        ),
                        _ActionTile(
                          icon: Symbols.compress_rounded,
                          label: 'Compress',
                          onTap: () {
                            final NavigatorState nav = Navigator.of(context);
                            nav.pop();
                            ExportSheet.openForDocument(
                              nav.context,
                              ref,
                              ids: <String>[document.id],
                              title: document.title,
                              pageCount: document.pageCount,
                              format: ExportFormat.pdf,
                              quality: ExportQuality.medium,
                            );
                          },
                        ),
                        _ActionTile(
                          icon: Symbols.download_rounded,
                          label: 'Save Gallery',
                          onTap: () async {
                            final NavigatorState nav = Navigator.of(context);
                            final Future<String?> work = ref
                                .read(exportControllerProvider.notifier)
                                .addToGallery(document.id, document.title);
                            nav.pop();
                            final String? problem = await work;
                            if (!nav.mounted) return;
                            showAppSnackbar(
                              context: nav.context,
                              message:
                                  problem ?? 'Saved pages to photo gallery',
                            );
                          },
                        ),
                        _ActionTile(
                          icon: Symbols.delete_rounded,
                          label: 'Delete',
                          iconColor: docColors.destructiveText,
                          iconBg: docColors.destructiveTint,
                          textColor: docColors.destructiveText,
                          onTap: () {
                            Navigator.of(context).pop();
                            onDeleteDoc();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // File Management Header
                    Text(
                      'File management',
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),

                    SheetOptionTile(
                      icon: Symbols.drive_file_move_rounded,
                      label: 'Move to Folder',
                      onTap: () {
                        Navigator.of(context).pop();
                        showAppSnackbar(
                          context: context,
                          message: 'Moved to Folder: Scans',
                        );
                      },
                    ),
                    SheetOptionTile(
                      icon: Symbols.content_copy_rounded,
                      label: 'Make a Copy',
                      onTap: () {
                        Navigator.of(context).pop();
                        showAppSnackbar(
                          context: context,
                          message: 'Created duplicate copy',
                        );
                      },
                    ),
                    SheetOptionTile(
                      icon: Symbols.dashboard_rounded,
                      label: 'MultiSide Doc / Collage',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.docColors.goldTint,
                          borderRadius: AppRadii.roundedPill,
                        ),
                        child: Text(
                          'PRO',
                          style: AppTypography.labelSm.copyWith(
                            color: context.docColors.goldText,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        showAppSnackbar(
                          context: context,
                          message: 'Collage tool available with Pro',
                        );
                      },
                    ),
                    SheetOptionTile(
                      icon: document.isFavorite
                          ? Symbols.star_rounded
                          : Symbols.star_outline_rounded,
                      iconColor: document.isFavorite
                          ? context.docColors.gold
                          : null,
                      label: 'Mark as Favorite',
                      trailing: Icon(
                        document.isFavorite
                            ? Symbols.check_box_rounded
                            : Symbols.check_box_outline_blank_rounded,
                        size: 20,
                        color: document.isFavorite
                            ? context.docColors.control
                            : context.mutedText,
                      ),
                      onTap: onFavoriteToggle,
                    ),
                    SheetOptionTile(
                      icon: Symbols.text_fields_rounded,
                      label: 'OCR Extract All Text',
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push(AppRoutes.ocrResult);
                      },
                    ),
                    SheetOptionTile(
                      icon: Symbols.info_rounded,
                      label: 'Document details',
                      onTap: () {
                        final NavigatorState nav = Navigator.of(context);
                        nav.pop();
                        DocumentDetailsSheet.show(nav.context, ref, document);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Storage Location: Device Internal / Scans',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                PrimaryButton(
                  label: 'Done',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.iconBg,
    this.textColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBg;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Material(
      color: docColors.surfaceSubdued,
      borderRadius: AppRadii.roundedInput,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedInput,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg ?? surface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(icon, size: 20, color: iconColor ?? onSurface),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppTypography.labelSm.copyWith(
                  color: textColor ?? onSurface,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
