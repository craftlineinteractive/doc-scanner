import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../export/domain/file_name_validator.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/compression_estimator.dart';
import '../../domain/merge_plan.dart';
import '../../domain/pdf_source.dart';
import '../../domain/pdf_tools_repository.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../dialogs/unlock_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../widgets/merge_source_row.dart';
import '../widgets/tool_sticky_footer.dart';

/// Reorderable multi-PDF merge screen with lock check and live page/size summary.
class MergePdfScreen extends ConsumerStatefulWidget {
  const MergePdfScreen({
    super.key,
    this.initialSourceId,
    this.initialState,
  });

  final String? initialSourceId;
  final String? initialState;

  @override
  ConsumerState<MergePdfScreen> createState() => _MergePdfScreenState();
}

class _MergePdfScreenState extends ConsumerState<MergePdfScreen> {
  final List<PdfSource> _items = <PdfSource>[];
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final List<PdfSource> all = ref.read(pdfToolsRepositoryProvider).getSources();
    final String defaultName = uniqueName(
      'Merged_Document',
      all.map((PdfSource s) => s.baseName),
    );
    _nameController = TextEditingController(text: defaultName);
    _seedInitial(all);
  }

  void _seedInitial(List<PdfSource> all) {
    if (widget.initialState == 'valid3') {
      _items.addAll(all.take(3));
      return;
    }
    if (widget.initialState == 'single') {
      _items.add(all.first);
      return;
    }
    if (widget.initialState == 'locked') {
      _items.add(all.first);
      final PdfSource locked = all.firstWhere((PdfSource s) => s.isEncrypted);
      _items.add(locked);
      return;
    }
    final PdfSource? initial = findPdfSourceById(ref, widget.initialSourceId);
    if (initial != null) {
      _items.add(initial);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openInitialPicker();
      });
    }
  }

  Future<void> _openInitialPicker() async {
    final List<PdfSource>? picked = await PdfSourcePickerSheet.pickMultiple(
      context,
    );
    if (!mounted) return;
    if (picked == null || picked.isEmpty) {
      if (GoRouter.maybeOf(context)?.canPop() == true) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
      return;
    }
    setState(() => _items.addAll(picked));
  }

  Future<void> _addMore() async {
    final Set<String> existing = _items.map((PdfSource s) => s.id).toSet();
    final List<PdfSource>? picked = await PdfSourcePickerSheet.pickMultiple(
      context,
      alreadySelectedIds: existing,
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      setState(() => _items.addAll(picked));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> unlocked = ref.watch(unlockedPdfIdsProvider);
    final MergeValidationResult validation = validateMerge(_items, unlocked);
    final NameValidationResult nameVal = FileNameValidator.validate(
      _nameController.text,
    );
    final String? error = validation.error ?? nameVal.errorMessage;
    final bool canMerge = validation.isValid && nameVal.isValid;
    final DocColors docColors = context.docColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Merge PDFs'),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: <Widget>[
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: _items.length,
                  onReorderItem: (int oldIndex, int newIndex) {
                    setState(() {
                      final PdfSource moved = _items.removeAt(oldIndex);
                      _items.insert(newIndex, moved);
                    });
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final PdfSource item = _items[index];
                    final bool isLocked =
                        item.isEncrypted && !unlocked.contains(item.id);
                    return MergeSourceRow(
                      key: ValueKey<String>(item.id),
                      index: index,
                      source: item,
                      isLocked: isLocked,
                      onUnlockTap: () => UnlockDialog.show(context, source: item),
                      onRemove: () => setState(() => _items.removeAt(index)),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xs),
                SecondaryButton(
                  label: 'Add PDFs',
                  icon: const Icon(Symbols.add_rounded, size: 18),
                  onPressed: _addMore,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    borderRadius: AppRadii.roundedCard,
                  ),
                  child: Text(
                    '${_items.length} ${_items.length == 1 ? 'file' : 'files'} • '
                    '${validation.totalPages} pages • '
                    'about ${formatPdfSizeMb(validation.estimatedSizeMb)}',
                    style: AppTypography.labelMd.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _nameController,
                  label: 'Merged file name',
                  hintText: 'Merged_Document',
                  errorText: nameVal.errorMessage,
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          '.pdf',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          ToolStickyFooter(
            buttonLabel: 'Merge PDFs',
            errorReason: error,
            onPressed: canMerge
                ? () {
                    final String fileName = '${nameVal.trimmed}.pdf';
                    SimulatedJobDialog.run(
                      context,
                      ref,
                      label: 'Merging PDFs...',
                      pageCount: validation.totalPages,
                      result: ToolResult(
                        title: 'PDFs merged',
                        fileNames: <String>[fileName],
                        sizeLabel: formatPdfSizeMb(validation.estimatedSizeMb),
                        pageCount: validation.totalPages,
                      ),
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
