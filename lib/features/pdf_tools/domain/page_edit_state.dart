import 'tool_limits.dart';

class PageEditItem {
  const PageEditItem({
    required this.originalIndex,
    this.quarterTurns = 0,
    this.deleted = false,
  });

  final int originalIndex;
  final int quarterTurns;
  final bool deleted;

  PageEditItem copyWith({int? quarterTurns, bool? deleted}) {
    return PageEditItem(
      originalIndex: originalIndex,
      quarterTurns: quarterTurns ?? this.quarterTurns,
      deleted: deleted ?? this.deleted,
    );
  }
}

class PageEditState {
  const PageEditState._({
    required this.pages,
    required this.undoStack,
    required this.redoStack,
    this.error,
  });

  factory PageEditState.initial(int pageCount) {
    return PageEditState._(
      pages: <PageEditItem>[
        for (int i = 0; i < pageCount; i++) PageEditItem(originalIndex: i),
      ],
      undoStack: const <List<PageEditItem>>[],
      redoStack: const <List<PageEditItem>>[],
    );
  }

  final List<PageEditItem> pages;
  final List<List<PageEditItem>> undoStack;
  final List<List<PageEditItem>> redoStack;
  final String? error;

  int get remainingCount => pages.where((PageEditItem p) => !p.deleted).length;
  int get rotatedCount =>
      pages.where((PageEditItem p) => !p.deleted && p.quarterTurns != 0).length;
  int get deletedCount => pages.where((PageEditItem p) => p.deleted).length;
  bool get hasChanges =>
      pages.any((PageEditItem p) => p.deleted || p.quarterTurns != 0);
  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  String get summaryText {
    final List<String> parts = <String>[];
    if (rotatedCount > 0) {
      parts.add(
        '$rotatedCount ${rotatedCount == 1 ? 'page' : 'pages'} rotated',
      );
    }
    if (deletedCount > 0) {
      parts.add(
        '$deletedCount ${deletedCount == 1 ? 'page' : 'pages'} deleted',
      );
    }
    if (parts.isEmpty) return 'No changes yet';
    return parts.join(', ');
  }

  PageEditState _push(List<PageEditItem> nextPages) {
    final List<List<PageEditItem>> nextUndo = <List<PageEditItem>>[
      ...undoStack,
      pages,
    ];
    if (nextUndo.length > PdfToolLimits.maxPageEditHistory) {
      nextUndo.removeAt(0);
    }
    return PageEditState._(
      pages: nextPages,
      undoStack: nextUndo,
      redoStack: const <List<PageEditItem>>[],
    );
  }

  PageEditState rotate(Set<int> indices, {required bool clockwise}) {
    if (indices.isEmpty) return clearError();
    bool changed = false;
    final List<PageEditItem> next = <PageEditItem>[
      for (int i = 0; i < pages.length; i++)
        if (indices.contains(i) && !pages[i].deleted) ...<PageEditItem>[
          () {
            changed = true;
            final int delta = clockwise ? 1 : 3;
            return pages[i].copyWith(
              quarterTurns: (pages[i].quarterTurns + delta) % 4,
            );
          }(),
        ] else
          pages[i],
    ];
    if (!changed) return clearError();
    return _push(next);
  }

  PageEditState delete(Set<int> indices) {
    if (indices.isEmpty) return clearError();
    final int afterDelete = <int>[
      for (int i = 0; i < pages.length; i++)
        if (!pages[i].deleted && !indices.contains(i)) i,
    ].length;
    if (afterDelete < 1) {
      return PageEditState._(
        pages: pages,
        undoStack: undoStack,
        redoStack: redoStack,
        error: 'A PDF needs at least one page',
      );
    }
    final List<PageEditItem> next = <PageEditItem>[
      for (int i = 0; i < pages.length; i++)
        if (indices.contains(i))
          pages[i].copyWith(deleted: true)
        else
          pages[i],
    ];
    return _push(next);
  }

  PageEditState restore(Set<int> indices) {
    if (indices.isEmpty) return clearError();
    bool changed = false;
    final List<PageEditItem> next = <PageEditItem>[
      for (int i = 0; i < pages.length; i++)
        if (indices.contains(i) && pages[i].deleted) ...<PageEditItem>[
          () {
            changed = true;
            return pages[i].copyWith(deleted: false);
          }(),
        ] else
          pages[i],
    ];
    if (!changed) return clearError();
    return _push(next);
  }

  PageEditState undo() {
    if (!canUndo) return clearError();
    final List<List<PageEditItem>> nextUndo = List<List<PageEditItem>>.from(
      undoStack,
    );
    final List<PageEditItem> prev = nextUndo.removeLast();
    return PageEditState._(
      pages: prev,
      undoStack: nextUndo,
      redoStack: <List<PageEditItem>>[...redoStack, pages],
    );
  }

  PageEditState redo() {
    if (!canRedo) return clearError();
    final List<List<PageEditItem>> nextRedo = List<List<PageEditItem>>.from(
      redoStack,
    );
    final List<PageEditItem> next = nextRedo.removeLast();
    return PageEditState._(
      pages: next,
      undoStack: <List<PageEditItem>>[...undoStack, pages],
      redoStack: nextRedo,
    );
  }

  PageEditState clearError() {
    if (error == null) return this;
    return PageEditState._(
      pages: pages,
      undoStack: undoStack,
      redoStack: redoStack,
    );
  }
}
