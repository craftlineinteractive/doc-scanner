sealed class DocumentResolution<T> {
  const DocumentResolution();
}

class DocumentFound<T> extends DocumentResolution<T> {
  const DocumentFound(this.document);
  final T document;
}

class DocumentFixture<T> extends DocumentResolution<T> {
  const DocumentFixture(this.id);
  final String id;
}

class DocumentNotFound<T> extends DocumentResolution<T> {
  const DocumentNotFound(this.id);
  final String id;
}

/// Resolves [id] against [documents], allowing gallery [fixtureIds] only when
/// injected by demo/test overrides. Production defaults to no fixture fallback.
DocumentResolution<T> resolveDocument<T>(
  String id,
  List<T> documents,
  String Function(T item) getId, {
  Set<String> fixtureIds = const <String>{},
}) {
  for (final T doc in documents) {
    if (getId(doc) == id) {
      return DocumentFound<T>(doc);
    }
  }
  if (fixtureIds.contains(id)) {
    return DocumentFixture<T>(id);
  }
  return DocumentNotFound<T>(id);
}
