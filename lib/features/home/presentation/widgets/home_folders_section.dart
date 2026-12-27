import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/cards/folder_tile.dart';
import '../../../../core/widgets/chips/count_badge.dart';
import '../../../folders/presentation/sheets/folder_options_sheet.dart';
import '../../../folders/presentation/sheets/new_folder_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../settings/domain/app_date_formatter.dart';
import '../../application/home_providers.dart';

/// Folders section displaying folder count and category tiles on the Home screen.
class HomeFoldersSection extends ConsumerWidget {
  const HomeFoldersSection({
    super.key,
    required this.folders,
    this.parentId,
    this.onFolderTap,
    this.onFolderLongPress,
  });

  final List<ScanFolder> folders;

  /// The folder they are in, which also gets the new ones; null on Home.
  final String? parentId;
  final ValueChanged<ScanFolder>? onFolderTap;
  final ValueChanged<ScanFolder>? onFolderLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final DateTime now = ref.watch(libraryClockProvider)();
    final AppDateFormatter dates = ref.watch(appDateFormatterProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      AppStrings.folders,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  CountBadge(count: folders.length),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Symbols.create_new_folder_rounded, size: 20),
              color: Theme.of(context).colorScheme.onSurface,
              tooltip: 'New folder',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => NewFolderSheet.show(context, parentId: parentId),
            ),
          ],
        ),
        if (folders.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),

          // 3-column folder grid wrapped into rows of 3
          for (int start = 0; start < folders.length; start += 3) ...<Widget>[
            if (start > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              children: List<Widget>.generate(3, (int col) {
                final int index = start + col;
                if (index >= folders.length) {
                  return const Expanded(child: SizedBox.shrink());
                }
                final ScanFolder folder = folders[index];
                final (
                  Color accent,
                  Color pastel,
                ) = FolderStyleTokens.resolveColors(
                  folder.categoryColorKey,
                  docColors,
                );

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: col < 2 ? AppSpacing.sm : 0,
                    ),
                    child: FolderTile(
                      title: folder.name,
                      itemCountText: dates.folderSummary(
                        itemCount: folder.itemCount,
                        lastModified: folder.lastModified,
                        now: now,
                      ),
                      icon: Icon(folder.icon),
                      accentColor: accent,
                      pastelBackgroundColor: pastel,
                      onTap: () {
                        if (onFolderTap != null) {
                          onFolderTap!(folder);
                        } else {
                          context.push(AppRoutes.folderDetailPath(folder.id));
                        }
                      },
                      onLongPress: () {
                        if (onFolderLongPress != null) {
                          onFolderLongPress!(folder);
                        } else {
                          FolderOptionsSheet.show(
                            context,
                            folder: folder,
                            itemCount: folder.itemCount,
                          );
                        }
                      },
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ],
    );
  }
}
