import 'dart:typed_data';

/// Real pictures for library cards.
abstract interface class ThumbnailRepository {
  /// Small JPEG of the document's first page, or `null` when there is no
  /// usable page file. Never throws.
  Future<Uint8List?> forDocument(String documentId);
}
