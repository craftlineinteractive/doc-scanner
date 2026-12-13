import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/application/library_store.dart';
import '../../../settings/application/settings_provider.dart';
import '../../application/tags_store.dart';
import '../../domain/tag.dart';
import '../../domain/tag_rules.dart';
import '../dialogs/delete_tag_dialog.dart';
import '../sheets/tag_editor_sheet.dart';

/// Screen for creating, renaming, recolouring, deleting, and filtering by tags.
class ManageTagsScreen extends ConsumerWidget {
  const ManageTagsScreen({super.key, this.initialState});

  final String? initialState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Tag> tags = ref.watch(tagsStoreProvider).tags;
    final List<ScanDocument> docs = ref.watch(libraryStoreProvider).documents;
    final Map<String, int> counts = tagCounts(
      docs.map((ScanDocument d) => d.tagIds),
    );
    final bool tagsEnabled = ref.watch(
      settingsProvider.select((s) => s.tags),
    );

    if (initialState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (initialState == 'newEmpty') {
          TagEditorSheet.show(context);
        } else if (initialState == 'newDuplicate') {
          TagEditorSheet.show(context, initialName: 'Invoice');
        } else if (initialState == 'editColor' && tags.isNotEmpty) {
          TagEditorSheet.show(context, editingTag: tags.first);
        } else if (initialState == 'deleteDialog' && tags.isNotEmpty) {
          DeleteTagDialog.show(
            context,
            tag: tags.first,
            documentCount: counts[tags.first.id] ?? 0,
          );
        }
      });
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Manage Tags'),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.sm,
              AppSpacing.screenMargin,
              AppSpacing.xs,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${tags.length} of ${TagLimits.maxTags} tags',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Expanded(
            child: tags.isEmpty
                ? EmptyState(
                    illustration: Icon(
                      Symbols.label_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: 'No tags yet',
                    description: 'Create tags to group documents your way.',
                    showScanHints: false,
                    action: SizedBox(
                      width: 180,
                      child: PrimaryButton(
                        label: 'Create a tag',
                        onPressed: () => TagEditorSheet.show(context),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.screenMargin),
                    itemCount: tags.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (BuildContext context, int index) {
                      final Tag tag = tags[index];
                      final int docCount = counts[tag.id] ?? 0;
                      return _TagManageRow(
                        tag: tag,
                        docCount: docCount,
                        onTap: () {
                          if (!tagsEnabled) {
                            showAppSnackbar(
                              context: context,
                              message:
                                  'Turn on Tags in Settings to filter by tag',
                              undoLabel: 'Settings',
                              onUndo: () =>
                                  GoRouter.maybeOf(context)?.push(AppRoutes.settings),
                            );
                            return;
                          }
                          ref.read(homeTagFilterProvider.notifier).select(tag.id);
                          GoRouter.maybeOf(context)?.go(AppRoutes.home);
                        },
                        onRename: () =>
                            TagEditorSheet.show(context, editingTag: tag),
                        onRecolor: () =>
                            TagEditorSheet.show(context, editingTag: tag),
                        onDelete: () async {
                          final bool ok = await DeleteTagDialog.show(
                            context,
                            tag: tag,
                            documentCount: docCount,
                          );
                          if (ok && context.mounted) {
                            ref
                                .read(tagsStoreProvider.notifier)
                                .deleteTag(tag.id);
                            showAppSnackbar(
                              context: context,
                              message: 'Tag deleted',
                              onUndo: () => ref
                                  .read(tagsStoreProvider.notifier)
                                  .undoDeleteTag(),
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
          if (tags.isNotEmpty)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenMargin),
                child: PrimaryButton(
                  label: 'New tag',
                  icon: const Icon(Symbols.add_rounded, size: 18),
                  onPressed: () => TagEditorSheet.show(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TagManageRow extends StatelessWidget {
  const _TagManageRow({
    required this.tag,
    required this.docCount,
    required this.onTap,
    required this.onRename,
    required this.onRecolor,
    required this.onDelete,
  });

  final Tag tag;
  final int docCount;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onRecolor;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final (Color dot, Color tint) = FolderStyleTokens.resolveColors(
      tag.colorKey,
      docColors,
    );

    return Material(
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.roundedCard,
        side: BorderSide(color: docColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        ),
        title: Text(
          tag.name,
          style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '$docCount ${docCount == 1 ? 'document' : 'documents'}',
          style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Tag options',
          icon: const Icon(Symbols.more_vert_rounded),
          onSelected: (String value) {
            if (value == 'rename') onRename();
            if (value == 'color') onRecolor();
            if (value == 'delete') onDelete();
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: 'rename',
              child: Text('Rename'),
            ),
            const PopupMenuItem<String>(
              value: 'color',
              child: Text('Change colour'),
            ),
            PopupMenuItem<String>(
              value: 'delete',
              child: Text(
                'Delete',
                style: TextStyle(color: docColors.destructiveText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
