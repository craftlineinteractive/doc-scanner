import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';
import '../widgets/async_library_op_runner.dart';

/// Modal dialog to reorder, name, and merge multiple selected documents.
class MergeDialog extends ConsumerStatefulWidget {
  const MergeDialog({super.key, required this.documentIds});

  final List<String> documentIds;

  static Future<bool?> show(
    BuildContext context, {
    required List<String> documentIds,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => MergeDialog(documentIds: documentIds),
    );
  }

  @override
  ConsumerState<MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends ConsumerState<MergeDialog> {
  late final TextEditingController _nameController;
  late List<String> _orderedIds;
  bool _keepOriginals = true;
  bool _hasEditedName = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'Merged Document');
    _orderedIds = List<String>.from(widget.documentIds);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  NameValidationResult _validateName(LibraryState library) {
    final List<String> rootNames = library.rootDocuments
        .map((ScanDocument d) => d.title)
        .toList();
    return NameValidator.validateDocumentName(
      _nameController.text,
      existingNames: rootNames,
    );
  }

  Future<void> _submit() async {
    final LibraryState library = ref.read(libraryStoreProvider);
    final NameValidationResult validation = _validateName(library);
    if (!validation.isValid) {
      setState(() => _hasEditedName = true);
      return;
    }

    final LibraryStoreNotifier store = ref.read(libraryStoreProvider.notifier);
    if (!store.runsHeavyOpsAsync) {
      store.mergeDocuments(
        _orderedIds,
        name: validation.trimmed,
        keepOriginals: _keepOriginals,
      );
      ref.read(selectionProvider.notifier).clear();

      final NavigatorState nav = Navigator.of(context);
      nav.pop(true);
      showAppSnackbar(
        context: nav.context,
        message: 'Documents merged',
        onUndo: () => store.undoLastAction(),
      );
      return;
    }

    final int docCount = _orderedIds.length;
    final SelectionNotifier selection = ref.read(selectionProvider.notifier);
    final NavigatorState nav = Navigator.of(context);
    final BuildContext host = nav.context;
    nav.pop(true);
    final ScanDocument? merged = await runAsyncLibraryOpWithProgress<ScanDocument?>(
      hostContext: host,
      title: 'Merging documents...',
      subtitle: 'Combining $docCount documents',
      action: (cancelToken) => store.mergeDocumentsAsync(
        _orderedIds,
        name: validation.trimmed,
        keepOriginals: _keepOriginals,
        cancelToken: cancelToken,
      ),
    );
    if (merged == null || !host.mounted) return;
    selection.clear();
    showAppSnackbar(
      context: host,
      message: 'Documents merged',
      onUndo: () => store.undoLastAction(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final DocColors docColors = context.docColors;
    final Map<String, ScanDocument> docById = <String, ScanDocument>{
      for (final ScanDocument doc in library.documents) doc.id: doc,
    };
    final List<ScanDocument> orderedDocs = <ScanDocument>[
      for (final String id in _orderedIds) ?docById[id],
    ];
    final int totalPages = orderedDocs.fold<int>(
      0,
      (int sum, ScanDocument d) => sum + d.pageCount,
    );
    final NameValidationResult validation = _validateName(library);
    final bool showError =
        !validation.isValid &&
        (_hasEditedName || _nameController.text.isNotEmpty);
    final double listHeight = (orderedDocs.length * 52.0).clamp(96.0, 176.0);

    return AppDialog(
      title: 'Merge ${orderedDocs.length} documents',
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                controller: _nameController,
                maxLength: NameValidator.maxLength,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() => _hasEditedName = true),
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'New document name',
                  counterText:
                      '${_nameController.text.length}/${NameValidator.maxLength}',
                  errorText: showError ? validation.errorMessage : null,
                  errorMaxLines: 2,
                  errorStyle: AppTypography.bodySm.copyWith(
                    color: docColors.destructive,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.roundedInput,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                height: listHeight,
                child: ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  itemCount: orderedDocs.length,
                  onReorderItem: (int oldIndex, int newIndex) {
                    setState(() {
                      final String moved = _orderedIds.removeAt(oldIndex);
                      _orderedIds.insert(newIndex, moved);
                    });
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final ScanDocument doc = orderedDocs[index];
                    return Container(
                      key: ValueKey<String>(doc.id),
                      height: 52,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: docColors.hairline),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          ReorderableDragStartListener(
                            index: index,
                            child: Semantics(
                              label: 'Reorder ${doc.title}',
                              child: const SizedBox(
                                width: 40,
                                height: 48,
                                child: Center(
                                  child: Icon(
                                    Symbols.drag_handle_rounded,
                                    size: 20,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 24,
                            height: 32,
                            child: MockDocumentPage(
                              variant: doc.thumbnailVariant,
                              showBorder: true,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          if (doc.isLocked) ...<Widget>[
                            const Icon(
                              Symbols.lock_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                          ],
                          Expanded(
                            child: Text(
                              doc.title,
                              style: AppTypography.bodyMd.copyWith(
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${doc.pageCount} pgs',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Total: $totalPages pages',
                style: AppTypography.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSwitch(
                value: _keepOriginals,
                title: 'Keep original documents',
                onChanged: (bool val) => setState(() => _keepOriginals = val),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextActionButton(
          label: AppStrings.cancel,
          color: AppColors.textMuted,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        TextActionButton(
          label: 'Merge',
          onPressed: validation.isValid && orderedDocs.length >= 2
              ? _submit
              : null,
        ),
      ],
    );
  }
}
