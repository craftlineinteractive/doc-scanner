import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../home/application/library_store.dart';
import '../../application/tags_store.dart';
import '../../domain/tag.dart';
import '../../domain/tag_rules.dart';

/// Tall keyboard-safe tri-state tag picker for single or bulk document tagging.
class TagPickerSheet extends ConsumerStatefulWidget {
  const TagPickerSheet({
    super.key,
    required this.docIds,
    this.initialSearch = '',
  });

  final Set<String> docIds;
  final String initialSearch;

  static Future<bool> show(
    BuildContext context, {
    required Set<String> docIds,
    String initialSearch = '',
  }) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final bool? applied = await AppBottomSheet.show<bool>(
      context: context,
      title: 'Tags',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: TagPickerSheet(docIds: docIds, initialSearch: initialSearch),
      ),
    );
    return applied == true;
  }

  @override
  ConsumerState<TagPickerSheet> createState() => _TagPickerSheetState();
}

class _TagPickerSheetState extends ConsumerState<TagPickerSheet> {
  late final TextEditingController _searchController;
  final Map<String, TriChoice> _choices = <String, TriChoice>{};
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _ensureInitialized(List<Tag> tags, List<Set<String>> docTagSets) {
    if (_initialized) return;
    _initialized = true;
    for (final Tag t in tags) {
      _choices[t.id] = computeTriState(docTagSets, t.id);
    }
  }

  void _cycle(String tagId) {
    setState(() {
      final TriChoice current = _choices[tagId] ?? TriChoice.none;
      _choices[tagId] = current == TriChoice.all
          ? TriChoice.none
          : TriChoice.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Tag> tags = ref.watch(tagsStoreProvider).tags;
    final List<ScanDocument> allDocs = ref.watch(libraryStoreProvider).documents;
    final Map<String, Set<String>> currentByDoc = <String, Set<String>>{
      for (final ScanDocument d in allDocs)
        if (widget.docIds.contains(d.id)) d.id: d.tagIds,
    };
    _ensureInitialized(tags, currentByDoc.values.toList());

    final TagAssignmentResult previewResult = applyTagSelection(
      currentByDoc,
      _choices,
    );
    final String query = _searchController.text.trim();
    final String lowerQ = query.toLowerCase();
    final List<Tag> filtered = lowerQ.isEmpty
        ? tags
        : tags
              .where((Tag t) => t.name.toLowerCase().contains(lowerQ))
              .toList();
    final bool exactMatch = tags.any(
      (Tag t) => t.name.trim().toLowerCase() == lowerQ,
    );
    final TagNameValidation createVal = validateTagName(query, tags);
    final bool showCreateRow =
        query.isNotEmpty &&
        !exactMatch &&
        tags.length < TagLimits.maxTags &&
        createVal.isValid;

    final int singleCount = widget.docIds.length == 1 &&
            previewResult.isValid &&
            previewResult.updated!.isNotEmpty
        ? previewResult.updated!.values.first.length
        : _choices.values.where((TriChoice c) => c == TriChoice.all).length;

    final DocColors docColors = context.docColors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (widget.docIds.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '${widget.docIds.length} documents selected',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            AppSearchField(
              controller: _searchController,
              hintText: 'Search or create tag',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (widget.docIds.length == 1)
              Text(
                '$singleCount of ${TagLimits.maxTagsPerDocument} tags on this document',
                style: AppTypography.labelSm.copyWith(
                  color: previewResult.error != null
                      ? docColors.destructiveText
                      : AppColors.textMuted,
                ),
              ),
            if (previewResult.error != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                previewResult.error!,
                style: AppTypography.bodySm.copyWith(
                  color: docColors.destructiveText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: ListView(
                children: <Widget>[
                  if (showCreateRow)
                    ListTile(
                      leading: Icon(
                        Symbols.add_circle_outline_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text("Create '${createVal.trimmed}'"),
                      onTap: () {
                        final Tag created = ref
                            .read(tagsStoreProvider.notifier)
                            .createTag(
                              name: createVal.trimmed,
                              colorKey: FolderStyleTokens.colorKeys[
                                  tags.length %
                                      FolderStyleTokens.colorKeys.length],
                            );
                        setState(() {
                          _choices[created.id] = TriChoice.all;
                          _searchController.clear();
                        });
                      },
                    ),
                  for (final Tag tag in filtered)
                    () {
                      final TriChoice choice =
                          _choices[tag.id] ?? TriChoice.none;
                      final bool? checkboxVal = switch (choice) {
                        TriChoice.all => true,
                        TriChoice.some => null,
                        TriChoice.none => false,
                      };
                      final String stateLabel = switch (choice) {
                        TriChoice.all => 'checked',
                        TriChoice.some => 'partially checked',
                        TriChoice.none => 'unchecked',
                      };
                      final (Color dot, _) = FolderStyleTokens.resolveColors(
                        tag.colorKey,
                        docColors,
                      );
                      return Semantics(
                        label: '${tag.name}, $stateLabel',
                        child: CheckboxListTile(
                          tristate: true,
                          value: checkboxVal,
                          onChanged: (_) => _cycle(tag.id),
                          secondary: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                          ),
                          title: Text(tag.name),
                        ),
                      );
                    }(),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: 'Apply',
                    onPressed: previewResult.isValid
                        ? () {
                            final String? err = ref
                                .read(libraryStoreProvider.notifier)
                                .assignTags(widget.docIds, _choices);
                            if (err != null) return;
                            final NavigatorState nav = Navigator.of(context);
                            nav.pop(true);
                            showAppSnackbar(
                              context: nav.context,
                              message: 'Tags updated',
                              onUndo: () => ref
                                  .read(libraryStoreProvider.notifier)
                                  .undoLastAction(),
                            );
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
