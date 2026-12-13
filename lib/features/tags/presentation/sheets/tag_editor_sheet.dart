import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/chips/tag_chip.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/tags_store.dart';
import '../../domain/tag.dart';
import '../../domain/tag_rules.dart';

/// Keyboard-safe bottom sheet for creating, renaming, or recolouring a tag.
class TagEditorSheet extends ConsumerStatefulWidget {
  const TagEditorSheet({
    super.key,
    this.editingTag,
    this.initialName,
  });

  final Tag? editingTag;
  final String? initialName;

  static Future<Tag?> show(
    BuildContext context, {
    Tag? editingTag,
    String? initialName,
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<Tag>(
      context: context,
      title: editingTag == null ? 'New tag' : 'Edit tag',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: TagEditorSheet(
          editingTag: editingTag,
          initialName: initialName,
        ),
      ),
    );
  }

  @override
  ConsumerState<TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends ConsumerState<TagEditorSheet> {
  late final TextEditingController _nameController;
  late String _colorKey;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.editingTag?.name ?? widget.initialName ?? '',
    );
    _colorKey = widget.editingTag?.colorKey ?? FolderStyleTokens.colorKeys.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Tag> existing = ref.watch(tagsStoreProvider).tags;
    final bool isCreate = widget.editingTag == null;
    final bool atLimit = isCreate && existing.length >= TagLimits.maxTags;
    final TagNameValidation val = validateTagName(
      _nameController.text,
      existing,
      excludeId: widget.editingTag?.id,
    );
    final bool canSubmit = val.isValid && !atLimit;
    final DocColors docColors = context.docColors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (atLimit) ...<Widget>[
              const InfoBanner(
                title: 'Tag limit reached',
                subtitle: 'You can create up to 30 tags',
                icon: Icon(Symbols.info_rounded),
                isWarning: true,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Tag name', style: AppTypography.labelMd),
                ),
                Text(
                  '${_nameController.text.length}/${TagLimits.maxTagNameLength}',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: _nameController,
              hintText: 'e.g. Receipts',
              autofocus: true,
              errorText: val.error,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Colour', style: AppTypography.labelMd),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final String key in FolderStyleTokens.colorKeys)
                  () {
                    final (Color color, _) = FolderStyleTokens.resolveColors(
                      key,
                      docColors,
                    );
                    final bool selected = _colorKey == key;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: '$key colour',
                      child: InkWell(
                        onTap: () => setState(() => _colorKey = key),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Symbols.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    );
                  }(),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Preview', style: AppTypography.labelMd),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: TagChip(
                name: val.isValid ? val.trimmed : 'Tag name',
                colorKey: _colorKey,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: isCreate ? 'Create' : 'Save',
                    onPressed: canSubmit
                        ? () {
                            final TagsStoreNotifier notifier = ref.read(
                              tagsStoreProvider.notifier,
                            );
                            final Tag result;
                            if (isCreate) {
                              result = notifier.createTag(
                                name: val.trimmed,
                                colorKey: _colorKey,
                              );
                            } else {
                              notifier.updateTag(
                                widget.editingTag!.id,
                                name: val.trimmed,
                                colorKey: _colorKey,
                              );
                              result = widget.editingTag!.copyWith(
                                name: val.trimmed,
                                colorKey: _colorKey,
                              );
                            }
                            Navigator.of(context).pop(result);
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
