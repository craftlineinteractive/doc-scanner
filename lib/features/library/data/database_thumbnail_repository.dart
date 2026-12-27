import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/database/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/storage/page_image_store.dart';
import '../../../core/storage/vault.dart';
import '../domain/thumbnail_repository.dart';

/// Most bytes of thumbnails kept in memory, about 300 cards.
const int kThumbnailMemoryBytes = 6 * 1024 * 1024;

/// Makes and keeps one small picture per document.
///
/// A picture is stale as soon as its page file is newer, so a changed page
/// gets a new one without anybody having to say so.
class DatabaseThumbnailRepository implements ThumbnailRepository {
  DatabaseThumbnailRepository({
    required this._db,
    required this._vault,
    required this._engine,
    this._memoryBytes = kThumbnailMemoryBytes,
  });

  final AppDatabase _db;
  final Future<Vault> Function() _vault;
  final ScanEngine _engine;
  final int _memoryBytes;

  final LinkedHashMap<String, ({String stamp, Uint8List jpeg})> _memory =
      LinkedHashMap<String, ({String stamp, Uint8List jpeg})>();
  final Map<String, Future<Uint8List?>> _running =
      <String, Future<Uint8List?>>{};
  int _used = 0;

  int get memoryUsed => _used;

  @override
  Future<Uint8List?> forDocument(String documentId) =>
      _running[documentId] ??= _load(documentId).whenComplete(() {
        _running.remove(documentId);
      });

  Future<Uint8List?> _load(String documentId) async {
    try {
      final PageRow? page = await _db.pagesDao.firstPage(documentId);
      if (page == null) return null;
      final Vault vault = await _vault();
      final File source = vault.absoluteFile(
        page.processedRelPath ?? page.originalRelPath,
      );
      // Twice at most: the page may change while its picture is being made.
      for (int attempt = 0; attempt < 2; attempt++) {
        final FileStat before = await source.stat();
        if (before.type != FileSystemEntityType.file) return null;
        final String stamp =
            '${page.id}/${before.size}/'
            '${before.modified.microsecondsSinceEpoch}';
        final ({String stamp, Uint8List jpeg})? kept = _memory.remove(
          documentId,
        );
        if (kept != null) {
          _used -= kept.jpeg.length;
          if (kept.stamp == stamp) return _keep(documentId, stamp, kept.jpeg);
        }

        final String? stored = page.thumbRelPath;
        if (stored != null) {
          final FileStat small = await vault.absoluteFile(stored).stat();
          if (small.type == FileSystemEntityType.file &&
              small.size > 0 &&
              !small.modified.isBefore(before.modified)) {
            return _keep(documentId, stamp, await vault.readBytes(stored));
          }
        }

        final EngineImage image = await _engine
            .load(
              LoadRequest(
                source: ImageSource.file(source.path),
                target: ScanTarget.thumbnail,
                priority: ScanPriority.background,
              ),
            )
            .result;
        final FileStat after = await source.stat();
        if (after.modified != before.modified || after.size != before.size) {
          continue;
        }
        final String path = await PageImageStore(
          vault,
        ).saveThumbnail(documentId, page.id, image.jpeg);
        await _db.pagesDao.setThumbnail(page.id, path);
        return _keep(documentId, stamp, image.jpeg);
      }
      return null;
    } on ScanException catch (e) {
      AppLogger.instance.w('Thumbnail not made', <String, Object?>{
        'failure': e.failure.name,
      });
      return null;
    } catch (_) {
      AppLogger.instance.w('Thumbnail not made');
      return null;
    }
  }

  Uint8List _keep(String documentId, String stamp, Uint8List jpeg) {
    if (jpeg.length > _memoryBytes) return jpeg;
    _memory[documentId] = (stamp: stamp, jpeg: jpeg);
    _used += jpeg.length;
    while (_used > _memoryBytes) {
      _used -= _memory.remove(_memory.keys.first)!.jpeg.length;
    }
    return jpeg;
  }
}
