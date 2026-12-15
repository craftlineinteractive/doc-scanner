import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/page_edit_state.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../widgets/rotate_page_grid_tile.dart';
import '../widgets/tool_sticky_footer.dart';

/// Multi-select page rotation and soft-deletion editor with 30-step Undo/Redo.
class RotateDeletePagesScreen extends ConsumerStatefulWidget {
  const RotateDeletePagesScreen({
    super.key,
    this.initialSourceId,
    this.initialState,
  });

  final String? initialSourceId;
  final String? initialState;

  @override
  ConsumerState<RotateDeletePagesScreen> createState() =>
      _RotateDeletePagesScreenState();
}

class _RotateDeletePagesScreenState
    extends ConsumerState<RotateDeletePagesScreen> {
  PdfSource? _source;
  late PageEditState _editState;
  final Set<int> _selected = <int>{};

  @override
  void initState() {
    super.initState();
    final PdfSource? found = findPdfSourceById(ref, widget.initialSourceId);
    final List<PdfSource> sources =
        ref.read(pdfToolsRepositoryProvider).getSources();
    if (found != null) {
      _initForSource(found);
    } else if (widget.initialState != null && sources.isNotEmpty) {
      _initForSource(sources.first);
      if (widget.initialState == 'edited') {
        _editState = _editState
            .rotate(<int>{0, 1}, clockwise: true)
            .delete(<int>{3});
        _selected.addAll(<int>{0, 2});
      } else if (widget.initialState == 'discardDialog') {
        _editState = _editState.rotate(<int>{0}, clockwise: true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleClose();
        });
      }
    } else {
      _editState = PageEditState.initial(6);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickInitial();
      });
    }
  }

  void _initForSource(PdfSource s) {
    _source = s;
    _editState = PageEditState.initial(s.pageCount);
  }

  Future<void> _pickInitial() async {
    final PdfSource? picked = await PdfSourcePickerSheet.pickSingle(context);
    if (!mounted) return;
    if (picked == null) {
      _popOut();
      return;
    }
    setState(() => _initForSource(picked));
  }

  void _popOut() {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go(AppRoutes.home);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _handleClose() async {
    if (!_editState.hasChanges) {
      _popOut();
      return;
    }
    final bool? discard = await ConfirmDialog.show(
      context: context,
      title: 'Discard changes?',
      message: 'Your unsaved page rotations and deletions will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
    );
    if (discard == true && mounted) {
      _popOut();
    }
  }

  void _deleteSelected() {
    final PageEditState next = _editState.delete(_selected);
    if (next.error != null) {
      showAppSnackbar(context: context, message: next.error!);
      return;
    }
    setState(() => _editState = next);
  }

  @override
  Widget build(BuildContext context) {
    final PdfSource? source = _source;
    if (source == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const BackTitleBar(title: 'Rotate / Delete'),
        body: const SizedBox.shrink(),
      );
    }

    final DocColors docColors = context.docColors;
    final bool allSelected = _selected.length == _editState.pages.length;

    return PopScope(
      canPop: !_editState.hasChanges,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _handleClose();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: BackTitleBar(
          title: 'Rotate / Delete',
          onBack: _handleClose,
          actions: <Widget>[
            TextActionButton(
              label: allSelected ? 'Clear' : 'Select all',
              onPressed: () {
                setState(() {
                  if (allSelected) {
                    _selected.clear();
                  } else {
                    _selected.addAll(
                      List<int>.generate(_editState.pages.length, (int i) => i),
                    );
                  }
                });
              },
            ),
          ],
        ),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.sm,
                AppSpacing.screenMargin,
                AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    '${_selected.length} selected',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _editState.summaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(AppSpacing.screenMargin),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.72,
                ),
                itemCount: _editState.pages.length,
                itemBuilder: (BuildContext context, int index) {
                  return RotatePageGridTile(
                    item: _editState.pages[index],
                    selected: _selected.contains(index),
                    onTap: () => setState(() {
                      if (_selected.contains(index)) {
                        _selected.remove(index);
                      } else {
                        _selected.add(index);
                      }
                    }),
                    onRestore: () => setState(
                      () => _editState = _editState.restore(<int>{index}),
                    ),
                  );
                },
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                border: Border(top: BorderSide(color: docColors.hairline)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Rotate left',
                      onPressed: _selected.isEmpty
                          ? null
                          : () => setState(
                              () => _editState = _editState.rotate(
                                _selected,
                                clockwise: false,
                              ),
                            ),
                      icon: const Icon(Symbols.rotate_left_rounded),
                    ),
                    IconButton(
                      tooltip: 'Rotate right',
                      onPressed: _selected.isEmpty
                          ? null
                          : () => setState(
                              () => _editState = _editState.rotate(
                                _selected,
                                clockwise: true,
                              ),
                            ),
                      icon: const Icon(Symbols.rotate_right_rounded),
                    ),
                    IconButton(
                      tooltip: 'Delete pages',
                      onPressed: _selected.isEmpty ? null : _deleteSelected,
                      icon: Icon(
                        Symbols.delete_rounded,
                        color: _selected.isEmpty
                            ? null
                            : docColors.destructiveText,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Restore pages',
                      onPressed: _selected.isEmpty
                          ? null
                          : () => setState(
                              () => _editState = _editState.restore(_selected),
                            ),
                      icon: const Icon(Symbols.restore_from_trash_rounded),
                    ),
                    IconButton(
                      tooltip: 'Undo',
                      onPressed: _editState.canUndo
                          ? () => setState(() => _editState = _editState.undo())
                          : null,
                      icon: const Icon(Symbols.undo_rounded),
                    ),
                    IconButton(
                      tooltip: 'Redo',
                      onPressed: _editState.canRedo
                          ? () => setState(() => _editState = _editState.redo())
                          : null,
                      icon: const Icon(Symbols.redo_rounded),
                    ),
                  ],
                ),
              ),
            ),
            ToolStickyFooter(
              buttonLabel: 'Save changes',
              onPressed: _editState.hasChanges
                  ? () {
                      SimulatedJobDialog.run(
                        context,
                        ref,
                        label: 'Saving changes...',
                        pageCount: _editState.remainingCount,
                        result: ToolResult(
                          title: 'PDF updated',
                          fileNames: <String>['${source.baseName}_edited.pdf'],
                          sizeLabel: source.sizeLabel,
                          pageCount: _editState.remainingCount,
                          extraLine: _editState.summaryText,
                        ),
                      );
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
