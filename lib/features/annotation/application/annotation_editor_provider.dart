import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/annotation.dart';
import '../domain/annotation_history.dart';
import '../domain/annotation_palette.dart';
import '../domain/normalized_point.dart';
import 'page_annotations_provider.dart';

/// Active interactive tools available in the annotation editor toolbar.
enum AnnotationTool { select, pen, highlighter, text, shapes, whiteout, eraser }

/// Complete state of an open annotation editor session.
class AnnotationEditorState {
  const AnnotationEditorState({
    required this.docId,
    required this.pageIndex,
    required this.pageCount,
    required this.historiesByPage,
    required this.dirtyPages,
    required this.activeTool,
    required this.colorByTool,
    required this.widthByTool,
    required this.shapeKind,
    this.selectedId,
    this.textDraft = '',
  });

  factory AnnotationEditorState.initial() {
    return const AnnotationEditorState(
      docId: '',
      pageIndex: 0,
      pageCount: 1,
      historiesByPage: <int, AnnotationHistory>{},
      dirtyPages: <int>{},
      activeTool: AnnotationTool.pen,
      colorByTool: <AnnotationTool, String>{
        AnnotationTool.pen: AnnotationPalette.inkKey,
        AnnotationTool.highlighter: AnnotationPalette.yellowKey,
        AnnotationTool.text: AnnotationPalette.inkKey,
        AnnotationTool.shapes: AnnotationPalette.inkKey,
      },
      widthByTool: <AnnotationTool, double>{
        AnnotationTool.pen: 0.008,
        AnnotationTool.highlighter: 0.045,
        AnnotationTool.shapes: 0.008,
        AnnotationTool.whiteout: 0.050,
        AnnotationTool.eraser: 0.050,
      },
      shapeKind: ShapeKind.rectangle,
    );
  }

  final String docId;
  final int pageIndex;
  final int pageCount;
  final Map<int, AnnotationHistory> historiesByPage;
  final Set<int> dirtyPages;
  final AnnotationTool activeTool;
  final Map<AnnotationTool, String> colorByTool;
  final Map<AnnotationTool, double> widthByTool;
  final ShapeKind shapeKind;
  final String? selectedId;
  final String textDraft;

  AnnotationHistory get currentHistory =>
      historiesByPage[pageIndex] ?? AnnotationHistory();

  List<Annotation> get currentAnnotations => currentHistory.present;
  bool get canUndo => currentHistory.canUndo;
  bool get canRedo => currentHistory.canRedo;
  bool get hasUnsavedChanges => dirtyPages.isNotEmpty;

  String get currentColorKey =>
      colorByTool[activeTool] ?? AnnotationPalette.inkKey;

  double get currentWidthNorm => widthByTool[activeTool] ?? 0.008;

  Annotation? get selectedAnnotation {
    if (selectedId == null) return null;
    for (final Annotation item in currentAnnotations) {
      if (item.id == selectedId) return item;
    }
    return null;
  }

  AnnotationEditorState copyWith({
    String? docId,
    int? pageIndex,
    int? pageCount,
    Map<int, AnnotationHistory>? historiesByPage,
    Set<int>? dirtyPages,
    AnnotationTool? activeTool,
    Map<AnnotationTool, String>? colorByTool,
    Map<AnnotationTool, double>? widthByTool,
    ShapeKind? shapeKind,
    String? selectedId,
    bool clearSelected = false,
    String? textDraft,
  }) {
    return AnnotationEditorState(
      docId: docId ?? this.docId,
      pageIndex: pageIndex ?? this.pageIndex,
      pageCount: pageCount ?? this.pageCount,
      historiesByPage: historiesByPage ?? this.historiesByPage,
      dirtyPages: dirtyPages ?? this.dirtyPages,
      activeTool: activeTool ?? this.activeTool,
      colorByTool: colorByTool ?? this.colorByTool,
      widthByTool: widthByTool ?? this.widthByTool,
      shapeKind: shapeKind ?? this.shapeKind,
      selectedId: clearSelected ? null : (selectedId ?? this.selectedId),
      textDraft: textDraft ?? this.textDraft,
    );
  }
}

/// Manages undo/redo, page switching, selection, and commits in the editor.
class AnnotationEditorNotifier extends Notifier<AnnotationEditorState> {
  int _idSeed = 1000;

  @override
  AnnotationEditorState build() => AnnotationEditorState.initial();

  String nextAnnotationId(String prefix) {
    _idSeed++;
    return '${prefix}_$_idSeed';
  }

  /// Starts an editor session for [docId] opening on [initialPage].
  void startSession({
    required String docId,
    required int initialPage,
    required int pageCount,
    AnnotationTool initialTool = AnnotationTool.pen,
    List<Annotation>? seededAnnotations,
    String? seededSelectedId,
  }) {
    final List<Annotation> initialItems =
        seededAnnotations ??
        ref.read(pageAnnotationsProvider.notifier).forPage(docId, initialPage);
    state = AnnotationEditorState.initial().copyWith(
      docId: docId,
      pageIndex: initialPage.clamp(0, math.max(0, pageCount - 1)),
      pageCount: math.max(1, pageCount),
      activeTool: initialTool,
      historiesByPage: <int, AnnotationHistory>{
        initialPage: AnnotationHistory.reset(initialItems),
      },
      selectedId: seededSelectedId,
    );
  }

  /// Switches to [targetPage], preserving current page history & loading target.
  void switchPage(int targetPage) {
    final int clamped = targetPage.clamp(0, math.max(0, state.pageCount - 1));
    if (clamped == state.pageIndex) return;
    final Map<int, AnnotationHistory> nextHistories =
        Map<int, AnnotationHistory>.from(state.historiesByPage);
    if (!nextHistories.containsKey(clamped)) {
      final List<Annotation> loaded = ref
          .read(pageAnnotationsProvider.notifier)
          .forPage(state.docId, clamped);
      nextHistories[clamped] = AnnotationHistory.reset(loaded);
    }
    state = state.copyWith(
      pageIndex: clamped,
      historiesByPage: nextHistories,
      clearSelected: true,
    );
  }

  void setTool(AnnotationTool tool) {
    state = state.copyWith(
      activeTool: tool,
      clearSelected: tool != AnnotationTool.select,
    );
  }

  void setColorKey(String key) {
    final Map<AnnotationTool, String> next = Map<AnnotationTool, String>.from(
      state.colorByTool,
    );
    next[state.activeTool] = key;
    state = state.copyWith(colorByTool: next);
  }

  void setWidthNorm(double widthNorm) {
    final Map<AnnotationTool, double> next = Map<AnnotationTool, double>.from(
      state.widthByTool,
    );
    next[state.activeTool] = widthNorm;
    state = state.copyWith(widthByTool: next);
  }

  void setShapeKind(ShapeKind kind) {
    state = state.copyWith(shapeKind: kind);
  }

  void select(String? id) {
    state = state.copyWith(selectedId: id, clearSelected: id == null);
  }

  /// Applies [nextList] as one undoable history step on the active page.
  void commitList(List<Annotation> nextList, {String? selectId}) {
    final AnnotationHistory updated = state.currentHistory.apply(nextList);
    final Map<int, AnnotationHistory> nextHistories =
        Map<int, AnnotationHistory>.from(state.historiesByPage);
    nextHistories[state.pageIndex] = updated;
    final Set<int> nextDirty = Set<int>.from(state.dirtyPages)
      ..add(state.pageIndex);
    state = state.copyWith(
      historiesByPage: nextHistories,
      dirtyPages: nextDirty,
      selectedId: selectId ?? state.selectedId,
      clearSelected:
          selectId == null &&
          (state.selectedId == null ||
              !nextList.any((a) => a.id == state.selectedId)),
    );
  }

  void undo() {
    if (!state.canUndo) return;
    final Map<int, AnnotationHistory> nextHistories =
        Map<int, AnnotationHistory>.from(state.historiesByPage);
    nextHistories[state.pageIndex] = state.currentHistory.undo();
    state = state.copyWith(
      historiesByPage: nextHistories,
      dirtyPages: Set<int>.from(state.dirtyPages)..add(state.pageIndex),
      clearSelected: true,
    );
  }

  void redo() {
    if (!state.canRedo) return;
    final Map<int, AnnotationHistory> nextHistories =
        Map<int, AnnotationHistory>.from(state.historiesByPage);
    nextHistories[state.pageIndex] = state.currentHistory.redo();
    state = state.copyWith(
      historiesByPage: nextHistories,
      dirtyPages: Set<int>.from(state.dirtyPages)..add(state.pageIndex),
      clearSelected: true,
    );
  }

  void deleteSelected() {
    final String? id = state.selectedId;
    if (id == null) return;
    final List<Annotation> next = state.currentAnnotations
        .where((Annotation item) => item.id != id)
        .toList();
    commitList(next);
  }

  void updateAnnotation(Annotation updatedItem, {bool selectAfter = true}) {
    final List<Annotation> next = <Annotation>[
      for (final Annotation item in state.currentAnnotations)
        if (item.id == updatedItem.id) updatedItem else item,
    ];
    commitList(next, selectId: selectAfter ? updatedItem.id : null);
  }

  /// Writes all edited page lists into [pageAnnotationsProvider].
  void saveAllChanges() {
    final Map<int, List<Annotation>> toSave = <int, List<Annotation>>{
      for (final int page in state.dirtyPages)
        if (state.historiesByPage[page] != null)
          page: state.historiesByPage[page]!.present,
    };
    ref
        .read(pageAnnotationsProvider.notifier)
        .setManyPages(state.docId, toSave);
  }

  /// Adds text centered at [center] (or updates existing [editingId]).
  void commitText({
    required NormalizedPoint center,
    required String text,
    required String colorKey,
    required double sizeNorm,
    String? editingId,
  }) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (editingId != null) {
      for (final Annotation item in state.currentAnnotations) {
        if (item.id == editingId && item is TextAnnotation) {
          updateAnnotation(
            item.copyWith(
              text: trimmed,
              colorKey: colorKey,
              sizeNorm: sizeNorm,
            ),
          );
          return;
        }
      }
    }
    final TextAnnotation added = TextAnnotation(
      id: nextAnnotationId('txt'),
      text: trimmed,
      colorKey: colorKey,
      sizeNorm: sizeNorm,
      center: center.clamp(),
    );
    commitList(<Annotation>[...state.currentAnnotations, added]);
  }
}

final NotifierProvider<AnnotationEditorNotifier, AnnotationEditorState>
annotationEditorProvider =
    NotifierProvider<AnnotationEditorNotifier, AnnotationEditorState>(
      AnnotationEditorNotifier.new,
    );
