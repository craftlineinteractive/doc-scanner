import 'annotation.dart';

/// Immutable multi-step undo/redo timeline for a page's annotations (max 50 steps).
class AnnotationHistory {
  AnnotationHistory({
    List<Annotation> present = const <Annotation>[],
    List<List<Annotation>> undoStack = const <List<Annotation>>[],
    List<List<Annotation>> redoStack = const <List<Annotation>>[],
  }) : present = List<Annotation>.unmodifiable(present),
       undoStack = List<List<Annotation>>.unmodifiable(undoStack),
       redoStack = List<List<Annotation>>.unmodifiable(redoStack);

  static const int maxUndoSteps = 50;

  final List<Annotation> present;
  final List<List<Annotation>> undoStack;
  final List<List<Annotation>> redoStack;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  /// Commits [newList] as a single undoable step and clears the redo stack.
  AnnotationHistory apply(List<Annotation> newList) {
    final List<List<Annotation>> nextUndo = <List<Annotation>>[
      ...undoStack,
      present,
    ];
    if (nextUndo.length > maxUndoSteps) {
      nextUndo.removeAt(0);
    }
    return AnnotationHistory(
      present: newList,
      undoStack: nextUndo,
      redoStack: const <List<Annotation>>[],
    );
  }

  /// Steps backward by one history frame, pushing the current list onto redo.
  AnnotationHistory undo() {
    if (!canUndo) return this;
    final List<Annotation> previous = undoStack.last;
    return AnnotationHistory(
      present: previous,
      undoStack: undoStack.sublist(0, undoStack.length - 1),
      redoStack: <List<Annotation>>[...redoStack, present],
    );
  }

  /// Reapplies the most recently undone annotation snapshot.
  AnnotationHistory redo() {
    if (!canRedo) return this;
    final List<Annotation> restored = redoStack.last;
    return AnnotationHistory(
      present: restored,
      undoStack: <List<Annotation>>[...undoStack, present],
      redoStack: redoStack.sublist(0, redoStack.length - 1),
    );
  }

  /// Resets stacks with [initial] without retaining prior history.
  static AnnotationHistory reset(List<Annotation> initial) {
    return AnnotationHistory(present: initial);
  }
}
