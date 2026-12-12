import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../signature/application/saved_signatures_provider.dart';
import '../../application/annotation_editor_provider.dart';
import '../../domain/annotation.dart';
import '../../domain/annotation_palette.dart';
import '../../domain/geometry.dart';
import '../../domain/normalized_point.dart';
import '../dialogs/text_annotation_dialog.dart';
import '../widgets/annotation_context_bar.dart';
import '../widgets/annotation_painter.dart';
import '../widgets/annotation_selection_overlay.dart';
import '../widgets/annotation_tool_row.dart';

/// Fullscreen vector annotation editor for Pen, Highlighter, Text, Shapes, Whiteout & Eraser.
class AnnotationEditorScreen extends ConsumerStatefulWidget {
  const AnnotationEditorScreen({
    super.key,
    this.docId = 'doc_saved_5',
    this.pageIndex = 0,
    this.pageCount = 5,
    this.initialTool = AnnotationTool.pen,
    this.initialState,
    this.seededAnnotations,
    this.seededSelectedId,
  });

  final String docId;
  final int pageIndex;
  final int pageCount;
  final AnnotationTool initialTool;
  final String? initialState;
  final List<Annotation>? seededAnnotations;
  final String? seededSelectedId;

  @override
  ConsumerState<AnnotationEditorScreen> createState() =>
      _AnnotationEditorScreenState();
}

class _AnnotationEditorScreenState
    extends ConsumerState<AnnotationEditorScreen> {
  final ValueNotifier<LiveAnnotationState?> _liveNotifier =
      ValueNotifier<LiveAnnotationState?>(null);
  final Set<String> _erasedIdsInGesture = <String>{};
  NormalizedPoint? _shapeStart;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initSession());
  }

  @override
  void didUpdateWidget(covariant AnnotationEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.docId != widget.docId ||
        oldWidget.pageIndex != widget.pageIndex ||
        oldWidget.initialTool != widget.initialTool ||
        oldWidget.initialState != widget.initialState) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initSession());
    }
  }

  void _initSession() {
    if (!mounted) return;
    ref
        .read(annotationEditorProvider.notifier)
        .startSession(
          docId: widget.docId,
          initialPage: widget.pageIndex,
          pageCount: widget.pageCount,
          initialTool: widget.initialTool,
          seededAnnotations: widget.seededAnnotations,
          seededSelectedId: widget.seededSelectedId,
        );
    if (widget.initialState == 'discardDialog') {
      _confirmDiscard();
    } else if (widget.initialState == 'textDialog') {
      _openTextDialog(const NormalizedPoint(0.5, 0.45));
    }
  }

  Future<void> _openTextDialog(
    NormalizedPoint center, {
    TextAnnotation? editing,
  }) async {
    final AnnotationEditorState editor = ref.read(annotationEditorProvider);
    final TextAnnotationInput? result = await TextAnnotationDialog.show(
      context,
      initialText: editing?.text ?? '',
      initialColorKey: editing?.colorKey ?? editor.currentColorKey,
      initialSizeNorm: editing?.sizeNorm ?? 0.044,
      isEditing: editing != null,
    );
    if (result != null && mounted) {
      ref
          .read(annotationEditorProvider.notifier)
          .commitText(
            center: editing?.center ?? center,
            text: result.text,
            colorKey: result.colorKey,
            sizeNorm: result.sizeNorm,
            editingId: editing?.id,
          );
    }
  }

  @override
  void dispose() {
    _liveNotifier.dispose();
    super.dispose();
  }

  Future<void> _confirmDiscard() async {
    final bool? discard = await ConfirmDialog.show(
      context: context,
      title: 'Discard changes?',
      message: 'Your unsaved annotations on this session will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
    );
    if (discard == true && mounted) {
      _popOut();
    }
  }

  void _handleClose() {
    if (ref.read(annotationEditorProvider).hasUnsavedChanges) {
      _confirmDiscard();
    } else {
      _popOut();
    }
  }

  void _handleDone() {
    ref.read(annotationEditorProvider.notifier).saveAllChanges();
    _popOut();
  }

  void _popOut() {
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(AppRoutes.home);
      }
    }
  }

  NormalizedPoint? _toPagePoint(Offset local, Size size) {
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > size.width ||
        local.dy > size.height) {
      return null;
    }
    return NormalizedPoint(
      (local.dx / size.width).clamp(0.0, 1.0),
      (local.dy / size.height).clamp(0.0, 1.0),
    );
  }

  void _onPanStart(DragStartDetails details, Size pageSize) {
    final NormalizedPoint? p = _toPagePoint(details.localPosition, pageSize);
    if (p == null) return;
    final AnnotationEditorState editor = ref.read(annotationEditorProvider);
    final AnnotationTool tool = editor.activeTool;

    if (tool == AnnotationTool.pen ||
        tool == AnnotationTool.highlighter ||
        tool == AnnotationTool.whiteout) {
      _liveNotifier.value = LiveAnnotationState.stroke(
        points: <NormalizedPoint>[p],
        tool: _strokeToolFor(tool),
        colorKey: editor.currentColorKey,
        widthNorm: editor.currentWidthNorm,
      );
    } else if (tool == AnnotationTool.eraser) {
      _erasedIdsInGesture.clear();
      _collectEraserHits(p, editor.currentWidthNorm * 0.5);
      _liveNotifier.value = LiveAnnotationState.eraser(
        eraserCenter: p,
        widthNorm: editor.currentWidthNorm,
      );
    } else if (tool == AnnotationTool.shapes) {
      _shapeStart = p;
      _liveNotifier.value = LiveAnnotationState.shape(
        shapeKind: editor.shapeKind,
        from: p,
        to: p,
        colorKey: editor.currentColorKey,
        widthNorm: editor.currentWidthNorm,
      );
    }
  }

  void _onPanUpdate(DragUpdateDetails details, Size pageSize) {
    final NormalizedPoint p = NormalizedPoint(
      (details.localPosition.dx / pageSize.width).clamp(0.0, 1.0),
      (details.localPosition.dy / pageSize.height).clamp(0.0, 1.0),
    );
    final LiveAnnotationState? live = _liveNotifier.value;
    if (live == null) return;
    final AnnotationEditorState editor = ref.read(annotationEditorProvider);

    if (live.points != null) {
      _liveNotifier.value = LiveAnnotationState.stroke(
        points: <NormalizedPoint>[...live.points!, p],
        tool: live.tool!,
        colorKey: live.colorKey,
        widthNorm: live.widthNorm,
      );
    } else if (live.eraserCenter != null) {
      _collectEraserHits(p, editor.currentWidthNorm * 0.5);
      _liveNotifier.value = LiveAnnotationState.eraser(
        eraserCenter: p,
        widthNorm: editor.currentWidthNorm,
      );
    } else if (live.shapeKind != null && _shapeStart != null) {
      _liveNotifier.value = LiveAnnotationState.shape(
        shapeKind: live.shapeKind!,
        from: _shapeStart!,
        to: p,
        colorKey: live.colorKey,
        widthNorm: live.widthNorm,
      );
    }
  }

  void _onPanEnd() {
    final LiveAnnotationState? live = _liveNotifier.value;
    _liveNotifier.value = null;
    final AnnotationEditorNotifier notifier = ref.read(
      annotationEditorProvider.notifier,
    );
    final AnnotationEditorState editor = ref.read(annotationEditorProvider);

    if (live?.points != null && live?.tool != null) {
      final List<NormalizedPoint> simplified = simplifyPoints(
        live!.points!,
        epsilon: 0.002,
      );
      final StrokeAnnotation created = StrokeAnnotation(
        id: notifier.nextAnnotationId('str'),
        tool: live.tool!,
        colorKey: live.colorKey,
        widthNorm: live.widthNorm,
        points: simplified,
      );
      notifier.commitList(<Annotation>[...editor.currentAnnotations, created]);
      return;
    }

    if (live?.eraserCenter != null && _erasedIdsInGesture.isNotEmpty) {
      final List<Annotation> remaining = editor.currentAnnotations
          .where((Annotation a) => !_erasedIdsInGesture.contains(a.id))
          .toList();
      _erasedIdsInGesture.clear();
      notifier.commitList(remaining);
      return;
    }

    if (live?.shapeKind != null && live?.from != null && live?.to != null) {
      final double dx = live!.to!.x - live.from!.x;
      final double dy = live.to!.y - live.from!.y;
      if (math.sqrt(dx * dx + dy * dy) < 0.01) return;
      final ShapeAnnotation created = ShapeAnnotation(
        id: notifier.nextAnnotationId('shp'),
        kind: live.shapeKind!,
        colorKey: live.colorKey,
        widthNorm: live.widthNorm,
        from: live.from!,
        to: live.to!,
      );
      notifier.commitList(<Annotation>[...editor.currentAnnotations, created]);
    }
  }

  void _onTapUp(TapUpDetails details, Size pageSize) {
    final NormalizedPoint? p = _toPagePoint(details.localPosition, pageSize);
    if (p == null) return;
    final AnnotationEditorState editor = ref.read(annotationEditorProvider);
    final AnnotationEditorNotifier notifier = ref.read(
      annotationEditorProvider.notifier,
    );
    if (editor.activeTool == AnnotationTool.text) {
      _openTextDialog(p);
      return;
    }
    if (editor.activeTool == AnnotationTool.select) {
      final List<Annotation> hits = hitTestAnnotations(
        p,
        0.02,
        editor.currentAnnotations,
        pageAspect: 0.707,
      );
      notifier.select(hits.isNotEmpty ? hits.last.id : null);
      return;
    }
    if (editor.activeTool == AnnotationTool.pen ||
        editor.activeTool == AnnotationTool.highlighter ||
        editor.activeTool == AnnotationTool.whiteout) {
      notifier.commitList(<Annotation>[
        ...editor.currentAnnotations,
        StrokeAnnotation(
          id: notifier.nextAnnotationId('dot'),
          tool: _strokeToolFor(editor.activeTool),
          colorKey: editor.currentColorKey,
          widthNorm: editor.currentWidthNorm,
          points: <NormalizedPoint>[p],
        ),
      ]);
    }
  }

  void _collectEraserHits(NormalizedPoint p, double radius) {
    final List<Annotation> current = ref
        .read(annotationEditorProvider)
        .currentAnnotations;
    final List<Annotation> hits = hitTestAnnotations(
      p,
      radius,
      current,
      pageAspect: 0.707,
    );
    for (final Annotation hit in hits) {
      _erasedIdsInGesture.add(hit.id);
    }
  }

  StrokeTool _strokeToolFor(AnnotationTool tool) {
    return switch (tool) {
      AnnotationTool.highlighter => StrokeTool.highlighter,
      AnnotationTool.whiteout => StrokeTool.whiteout,
      _ => StrokeTool.pen,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AnnotationEditorState state = ref.watch(annotationEditorProvider);
    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: !state.hasUnsavedChanges,
        onPopInvokedWithResult: (bool didPop, _) {
          if (!didPop) _handleClose();
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Container(
                  height: 56,
                  color: surface,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: <Widget>[
                      IconCircleButton(
                        icon: Icon(Symbols.close_rounded, color: onSurface),
                        tooltip: 'Close',
                        onPressed: _handleClose,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Annotate',
                          style: AppTypography.headlineMd.copyWith(
                            color: onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconCircleButton(
                        icon: Icon(
                          Symbols.undo_rounded,
                          color: state.canUndo
                              ? onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.35),
                        ),
                        tooltip: 'Undo',
                        onPressed: state.canUndo
                            ? () => ref
                                  .read(annotationEditorProvider.notifier)
                                  .undo()
                            : null,
                      ),
                      IconCircleButton(
                        icon: Icon(
                          Symbols.redo_rounded,
                          color: state.canRedo
                              ? onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.35),
                        ),
                        tooltip: 'Redo',
                        onPressed: state.canRedo
                            ? () => ref
                                  .read(annotationEditorProvider.notifier)
                                  .redo()
                            : null,
                      ),
                      IconCircleButton(
                        icon: Icon(
                          Symbols.check_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        tooltip: 'Done',
                        onPressed: _handleDone,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      children: <Widget>[
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 0.707,
                              child: LayoutBuilder(
                                builder:
                                    (BuildContext context, BoxConstraints box) {
                                      final Size pageSize = box.biggest;
                                      final List<Annotation> visibleItems =
                                          _erasedIdsInGesture.isEmpty
                                          ? state.currentAnnotations
                                          : state.currentAnnotations
                                                .where(
                                                  (a) => !_erasedIdsInGesture
                                                      .contains(a.id),
                                                )
                                                .toList();
                                      return RepaintBoundary(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTapUp: (TapUpDetails d) =>
                                              _onTapUp(d, pageSize),
                                          onPanStart: (DragStartDetails d) =>
                                              _onPanStart(d, pageSize),
                                          onPanUpdate: (DragUpdateDetails d) =>
                                              _onPanUpdate(d, pageSize),
                                          onPanEnd: (_) => _onPanEnd(),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: <Widget>[
                                              const MockDocumentPage(
                                                variant:
                                                    MockDocumentVariant.invoice,
                                                aspectRatio: 0.707,
                                                backgroundColor:
                                                    AnnotationPalette
                                                        .paperWhite,
                                              ),
                                              CustomPaint(
                                                painter:
                                                    CommittedAnnotationsPainter(
                                                      annotations: visibleItems,
                                                      signatureLookup:
                                                          sigState.findById,
                                                    ),
                                              ),
                                              CustomPaint(
                                                painter: LiveAnnotationPainter(
                                                  notifier: _liveNotifier,
                                                ),
                                              ),
                                              if (state.activeTool ==
                                                      AnnotationTool.select &&
                                                  state.selectedAnnotation !=
                                                      null)
                                                AnnotationSelectionOverlay(
                                                  selected:
                                                      state.selectedAnnotation!,
                                                  pageAspect: 0.707,
                                                  pageSize: pageSize,
                                                  onCommitUpdated:
                                                      (Annotation u) => ref
                                                          .read(
                                                            annotationEditorProvider
                                                                .notifier,
                                                          )
                                                          .updateAnnotation(u),
                                                  onDelete: () => ref
                                                      .read(
                                                        annotationEditorProvider
                                                            .notifier,
                                                      )
                                                      .deleteSelected(),
                                                  onDoubleTapText:
                                                      (TextAnnotation t) =>
                                                          _openTextDialog(
                                                            t.center,
                                                            editing: t,
                                                          ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                              ),
                            ),
                          ),
                        ),
                        if (state.pageCount > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: _PageSwitcherPill(
                              pageIndex: state.pageIndex,
                              pageCount: state.pageCount,
                              onChanged: (int p) => ref
                                  .read(annotationEditorProvider.notifier)
                                  .switchPage(p),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(top: BorderSide(color: docColors.hairline)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AnnotationContextBar(
                        state: state,
                        onColorSelected: (String key) => ref
                            .read(annotationEditorProvider.notifier)
                            .setColorKey(key),
                        onWidthChanged: (double w) => ref
                            .read(annotationEditorProvider.notifier)
                            .setWidthNorm(w),
                        onShapeSelected: (ShapeKind kind) => ref
                            .read(annotationEditorProvider.notifier)
                            .setShapeKind(kind),
                        onDeleteSelected: () => ref
                            .read(annotationEditorProvider.notifier)
                            .deleteSelected(),
                      ),
                      AnnotationToolRow(
                        activeTool: state.activeTool,
                        onToolSelected: (AnnotationTool tool) => ref
                            .read(annotationEditorProvider.notifier)
                            .setTool(tool),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageSwitcherPill extends StatelessWidget {
  const _PageSwitcherPill({
    required this.pageIndex,
    required this.pageCount,
    required this.onChanged,
  });

  final int pageIndex;
  final int pageCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedPill,
        border: Border.all(color: docColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            icon: Icon(
              Symbols.chevron_left_rounded,
              size: 18,
              color: onSurface,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: 'Previous page',
            onPressed: pageIndex > 0 ? () => onChanged(pageIndex - 1) : null,
          ),
          Text(
            'Page ${pageIndex + 1} of $pageCount',
            style: AppTypography.labelSm.copyWith(fontWeight: FontWeight.w600),
          ),
          IconButton(
            icon: Icon(
              Symbols.chevron_right_rounded,
              size: 18,
              color: onSurface,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            tooltip: 'Next page',
            onPressed: pageIndex < pageCount - 1
                ? () => onChanged(pageIndex + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
