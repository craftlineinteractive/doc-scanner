/// A saved page as the viewer shows it.
class StoredPage {
  const StoredPage({
    required this.id,
    required this.path,
    required this.filterKey,
    required this.width,
    required this.height,
  });

  final String id;

  /// Absolute path of the finished picture. Never logged. A change always
  /// makes a new file, so an old picture is never shown for a new page.
  final String path;
  final String filterKey;
  final int width;
  final int height;
}

/// Pages of saved documents, and the changes the viewer can make to them.
abstract interface class StoredPages {
  Future<List<StoredPage>> of(String documentId);

  /// Makes page [pageId] again from its untouched original. Changes run one
  /// after the other, so two quick turns are a half turn.
  Future<void> change(
    String documentId,
    String pageId, {
    int turns = 0,
    bool flip = false,
    String? filterKey,
  });

  /// Puts page number [from] at place [to]; the others move up or down.
  Future<void> move(String documentId, int from, int to);
}
