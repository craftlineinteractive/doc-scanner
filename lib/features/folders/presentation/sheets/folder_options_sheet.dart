import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../home/application/library_store.dart';
import '../../../home/presentation/sheets/move_to_folder_sheet.dart';
import '../dialogs/delete_folder_dialog.dart';
import '../dialogs/rename_folder_dialog.dart';
import 'new_folder_sheet.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';

/// Bottom sheet displaying actions for a folder (Rename, Style, Select, Delete).
class FolderOptionsSheet extends ConsumerWidget {
  const FolderOptionsSheet({
    super.key,
    required this.folder,
    required this.itemCount,
    this.onSelectItems,
    this.onFolderDeleted,
  });

  final ScanFolder folder;
  final int itemCount;
  final VoidCallback? onSelectItems;
  final VoidCallback? onFolderDeleted;

  static Future<void> show(
    BuildContext context, {
    required ScanFolder folder,
    required int itemCount,
    VoidCallback? onSelectItems,
    VoidCallback? onFolderDeleted,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: FolderOptionsSheet(
        folder: folder,
        itemCount: itemCount,
        onSelectItems: onSelectItems,
        onFolderDeleted: onFolderDeleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final (Color accent, Color tint) = FolderStyleTokens.resolveColors(
      folder.categoryColorKey,
      docColors,
    );
    final ScanFolder currentFolder = folder.copyWith(itemCount: itemCount);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: AppRadii.roundedInput,
                ),
                alignment: Alignment.center,
                child: Icon(currentFolder.icon, color: accent, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      currentFolder.name,
                      style: AppTypography.headlineSm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      ref
                          .watch(appDateFormatterProvider)
                          .folderSummary(
                            itemCount: currentFolder.itemCount,
                            lastModified: currentFolder.lastModified,
                            now: ref.watch(libraryClockProvider)(),
                          ),
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              // Leaves room for the sheet's close button.
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const SizedBox(height: AppSpacing.md),
          _FolderOptionTile(
            icon: Symbols.edit_rounded,
            label: 'Rename',
            onTap: () {
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              RenameFolderDialog.show(nav.context, folder: currentFolder);
            },
          ),
          _FolderOptionTile(
            icon: Symbols.palette_rounded,
            label: 'Change color and icon',
            onTap: () {
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              NewFolderSheet.show(nav.context, editingFolder: currentFolder);
            },
          ),
          _FolderOptionTile(
            icon: Symbols.create_new_folder_rounded,
            label: 'New folder inside',
            onTap: () {
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              NewFolderSheet.show(nav.context, parentId: currentFolder.id);
            },
          ),
          _FolderOptionTile(
            icon: Symbols.drive_file_move_rounded,
            label: 'Move folder',
            onTap: () {
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              MoveToFolderSheet.showForFolder(nav.context, currentFolder);
            },
          ),
          _FolderOptionTile(
            icon: Symbols.check_box_rounded,
            label: 'Select items',
            onTap: () {
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              if (onSelectItems != null) {
                onSelectItems!();
              } else {
                nav.context.push(
                  '${AppRoutes.folderDetailPath(currentFolder.id)}?state=selecting',
                );
              }
            },
          ),
          _FolderOptionTile(
            icon: Symbols.delete_rounded,
            label: 'Delete folder',
            subtitle: 'Everything inside moves to Trash',
            isDestructive: true,
            onTap: () async {
              final NavigatorState nav = Navigator.of(context);
              final int liveCount = ref
                  .read(libraryStoreProvider)
                  .documentsBelow(currentFolder.id);
              nav.pop();
              final bool deleted = await DeleteFolderDialog.show(
                nav.context,
                folder: currentFolder,
                itemCount: liveCount,
              );
              if (deleted) {
                onFolderDeleted?.call();
              }
            },
          ),
        ],
      ),
    );
  }
}

class _FolderOptionTile extends StatelessWidget {
  const _FolderOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color fg = isDestructive
        ? docColors.destructive
        : Theme.of(context).colorScheme.onSurface;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: AppSpacing.xs,
      leading: Icon(icon, color: fg),
      title: Text(
        label,
        style: AppTypography.bodyLg.copyWith(
          color: fg,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
      onTap: onTap,
    );
  }
}
