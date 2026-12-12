import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/annotation.dart';
import '../domain/annotation_repository.dart';

/// Repository backing persisted page annotations (swapped in Logic Phase).
final Provider<AnnotationRepository> annotationRepositoryProvider =
    Provider<AnnotationRepository>((Ref ref) => InMemoryAnnotationRepository());

String _pageKey(String docId, int pageIndex) => '$docId::$pageIndex';

/// Snapshot returned after batch-appending annotations (for single-step Undo).
class PageAnnotationUndoSnapshot {
  const PageAnnotationUndoSnapshot({
    required this.documentId,
    required this.previousPages,
  });

  final String documentId;
  final Map<int, List<Annotation>> previousPages;
}

/// Manages committed annotations per `(documentId, pageIndex)` in memory.
class PageAnnotationsNotifier extends Notifier<Map<String, List<Annotation>>> {
  @override
  Map<String, List<Annotation>> build() => <String, List<Annotation>>{};

  /// Returns the committed annotation list for [documentId] page [pageIndex].
  List<Annotation> forPage(String documentId, int pageIndex) {
    return state[_pageKey(documentId, pageIndex)] ??
        ref.read(annotationRepositoryProvider).loadPage(documentId, pageIndex);
  }

  /// Replaces the annotation list for a single page.
  void setPageAnnotations(
    String documentId,
    int pageIndex,
    List<Annotation> items,
  ) {
    final List<Annotation> immutable = List<Annotation>.unmodifiable(items);
    ref
        .read(annotationRepositoryProvider)
        .savePage(documentId, pageIndex, immutable);
    state = <String, List<Annotation>>{
      ...state,
      _pageKey(documentId, pageIndex): immutable,
    };
  }

  /// Commits updates across multiple pages in one state emission.
  void setManyPages(String documentId, Map<int, List<Annotation>> pages) {
    if (pages.isEmpty) return;
    final AnnotationRepository repo = ref.read(annotationRepositoryProvider);
    final Map<String, List<Annotation>> next =
        Map<String, List<Annotation>>.from(state);
    for (final MapEntry<int, List<Annotation>> entry in pages.entries) {
      final List<Annotation> immutable = List<Annotation>.unmodifiable(
        entry.value,
      );
      repo.savePage(documentId, entry.key, immutable);
      next[_pageKey(documentId, entry.key)] = immutable;
    }
    state = next;
  }

  /// Appends an annotation to every page in [pageIndices], returning an undo snapshot.
  PageAnnotationUndoSnapshot appendToPages(
    String documentId,
    List<int> pageIndices,
    Annotation Function(int pageIndex) buildItem,
  ) {
    final Map<int, List<Annotation>> previous = <int, List<Annotation>>{};
    final Map<int, List<Annotation>> updated = <int, List<Annotation>>{};
    for (final int pageIndex in pageIndices) {
      final List<Annotation> existing = forPage(documentId, pageIndex);
      previous[pageIndex] = List<Annotation>.unmodifiable(existing);
      updated[pageIndex] = <Annotation>[...existing, buildItem(pageIndex)];
    }
    setManyPages(documentId, updated);
    return PageAnnotationUndoSnapshot(
      documentId: documentId,
      previousPages: previous,
    );
  }

  /// Reverts a previous [appendToPages] batch using its captured snapshot.
  void restoreSnapshot(PageAnnotationUndoSnapshot snapshot) {
    setManyPages(snapshot.documentId, snapshot.previousPages);
  }
}

final NotifierProvider<PageAnnotationsNotifier, Map<String, List<Annotation>>>
pageAnnotationsProvider =
    NotifierProvider<PageAnnotationsNotifier, Map<String, List<Annotation>>>(
      PageAnnotationsNotifier.new,
    );
