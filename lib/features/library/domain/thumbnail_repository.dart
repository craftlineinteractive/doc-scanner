import 'dart:typed_data';

/// Real pictures for library cards.
abstract interface class ThumbnailRepository {
  /// Small JPEG of the document's first page, or `null` when there is no
  /// usable page file. Never throws.
  Future<Uint8List?> forDocument(String documentId);
}

/// Used in demo mode: cards keep their drawn pages.
class NoThumbnails implements ThumbnailRepository {
  const NoThumbnails();

  @override
  Future<Uint8List?> forDocument(String documentId) async => null;
}
