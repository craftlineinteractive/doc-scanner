import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/thumbnail_repository.dart';

/// `null` in demo mode, where cards keep their drawn pages.
final Provider<ThumbnailRepository?> thumbnailRepositoryProvider =
    Provider<ThumbnailRepository?>((Ref ref) => null);

/// A document at one moment. Any change to it moves the time on, which asks
/// for a fresh picture.
typedef ThumbnailKey = ({String documentId, DateTime modifiedAt});

final documentThumbnailProvider = FutureProvider.autoDispose
    .family<Uint8List?, ThumbnailKey>(
      (Ref ref, ThumbnailKey key) async =>
          ref.watch(thumbnailRepositoryProvider)?.forDocument(key.documentId),
    );
