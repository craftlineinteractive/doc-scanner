/// Explicit gallery fixture IDs that keep M5 fallback viewer data.
/// Logic phase: delete this constant and resolve every document from real storage.
const Set<String> kGalleryFixtureDocIds = <String>{
  'doc_post_scan',
  'doc_saved_5',
  'doc_multi_4',
};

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

/// Resolves [id] against [documents], preserving M5 gallery fixtures only for [fixtureIds].
DocumentResolution<T> resolveDocument<T>(
  String id,
  List<T> documents,
  String Function(T item) getId, {
  Set<String> fixtureIds = kGalleryFixtureDocIds,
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
