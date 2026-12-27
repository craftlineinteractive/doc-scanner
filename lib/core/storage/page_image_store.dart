import 'dart:typed_data';

import '../errors/app_failure.dart';
import 'vault.dart';
import 'vault_layout.dart';

/// Writes page pictures through the [Vault]: staged, flushed, then renamed, so
/// a crash leaves only a temp file that start-up clean-up removes.
class PageImageStore {
  const PageImageStore(this._vault);

  final Vault _vault;

  /// Stores the bytes exactly as received. An original is written once and
  /// never replaced; every edit is redone from it.
  Future<String> saveOriginal(
    String docId,
    String pageId,
    Uint8List bytes, {
    String ext = 'jpg',
  }) async {
    for (final String other in kAllowedPageExtensions) {
      if (await _vault.exists(VaultLayout.pageOriginal(docId, pageId, other))) {
        throw const AppException(
          AppFailure.validation('This page already has its original'),
        );
      }
    }
    final String path = VaultLayout.pageOriginal(docId, pageId, ext);
    await _vault.writeBytes(path, bytes);
    return path;
  }

  /// Stores the finished page, replacing an older one.
  Future<String> saveProcessed(String docId, String pageId, Uint8List jpeg) =>
      _write(VaultLayout.pageProcessed(docId, pageId), jpeg);

  Future<String> saveThumbnail(String docId, String pageId, Uint8List jpeg) =>
      _write(VaultLayout.pageThumb(docId, pageId), jpeg);

  Future<String> _write(String path, Uint8List bytes) async {
    await _vault.writeBytes(path, bytes);
    return path;
  }
}
