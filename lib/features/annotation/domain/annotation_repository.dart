import 'annotation.dart';

/// Abstraction boundary for persisting document page annotations.
/// Phase 2 swaps this in-memory store with SQLite / PDF burn-in persistence.
abstract class AnnotationRepository {
  List<Annotation> loadPage(String documentId, int pageIndex);
  void savePage(String documentId, int pageIndex, List<Annotation> items);
  Map<int, List<Annotation>> loadDocument(String documentId);
  void clearDocument(String documentId);
}

/// Default UI-phase in-memory [AnnotationRepository].
class InMemoryAnnotationRepository implements AnnotationRepository {
  InMemoryAnnotationRepository({
    Map<String, Map<int, List<Annotation>>>? initial,
  }) {
    if (initial != null) {
      for (final MapEntry<String, Map<int, List<Annotation>>> doc
          in initial.entries) {
        _store[doc.key] = <int, List<Annotation>>{
          for (final MapEntry<int, List<Annotation>> page in doc.value.entries)
            page.key: List<Annotation>.unmodifiable(page.value),
        };
      }
    }
  }

  final Map<String, Map<int, List<Annotation>>> _store =
      <String, Map<int, List<Annotation>>>{};

  @override
  List<Annotation> loadPage(String documentId, int pageIndex) {
    return _store[documentId]?[pageIndex] ?? const <Annotation>[];
  }

  @override
  void savePage(String documentId, int pageIndex, List<Annotation> items) {
    final Map<int, List<Annotation>> docMap =
        _store[documentId] ?? <int, List<Annotation>>{};
    docMap[pageIndex] = List<Annotation>.unmodifiable(items);
    _store[documentId] = docMap;
  }

  @override
  Map<int, List<Annotation>> loadDocument(String documentId) {
    final Map<int, List<Annotation>>? docMap = _store[documentId];
    if (docMap == null) return const <int, List<Annotation>>{};
    return Map<int, List<Annotation>>.unmodifiable(docMap);
  }

  @override
  void clearDocument(String documentId) {
    _store.remove(documentId);
  }
}
