import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../../core/database/app_database.dart';
import '../../../core/database/page_row_edits.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/page_edits.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/look/page_look.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/storage/page_image_store.dart';
import '../../../core/storage/vault.dart';
import '../../../core/utils/id_generator.dart';
import '../../scan_review/domain/scan_filter.dart';
import '../domain/stored_pages.dart';

/// Writes the new picture beside the old one, then changes the rows in one
/// step, then removes the old files. A stop in between leaves the old page.
class DatabaseStoredPages implements StoredPages {
  DatabaseStoredPages({
    required this._db,
    required this._vault,
    required this._engine,
    IdGenerator? ids,
  }) : _ids = ids ?? IdGenerator();

  final AppDatabase _db;
  final Future<Vault> Function() _vault;
  final ScanEngine _engine;
  final IdGenerator _ids;
  Future<void> _last = Future<void>.value();

  @override
  Future<List<StoredPage>> of(String documentId) async {
    final Vault vault = await _vault();
    return <StoredPage>[
      for (final PageRow row in await _db.pagesDao.listForDocument(documentId))
        StoredPage(
          id: row.id,
          path: vault
              .absoluteFile(row.processedRelPath ?? row.originalRelPath)
              .path,
          filterKey: row.filterKey,
          width: row.widthPx,
          height: row.heightPx,
        ),
    ];
  }

  @override
  Future<void> change(
    String documentId,
    String pageId, {
    int turns = 0,
    bool flip = false,
    String? filterKey,
  }) {
    final Future<void> work = _last.then(
      (_) => _change(documentId, pageId, turns, flip, filterKey),
    );
    _last = work.catchError((Object _) {});
    return work;
  }

  @override
  Future<void> move(String documentId, int from, int to) {
    final Future<void> work = _last.then((_) async {
      final List<String> ids = <String>[
        for (final PageRow r in await _db.pagesDao.listForDocument(documentId))
          r.id,
      ];
      if (from < 0 || from >= ids.length || to < 0 || to >= ids.length) return;
      ids.insert(to, ids.removeAt(from));
      await _db.pagesDao.reorder(documentId, ids);
    });
    _last = work.catchError((Object _) {});
    return work;
  }

  Future<void> _change(
    String documentId,
    String pageId,
    int turns,
    bool flip,
    String? filterKey,
  ) async {
    final Vault vault = await _vault();
    PageRow? row;
    for (final PageRow r in await _db.pagesDao.listForDocument(documentId)) {
      if (r.id == pageId) row = r;
    }
    if (row == null) throw const AppException(AppFailure.notFound());
    final PageEdits old = pageEditsOf(row);
    final PageEdits edits = PageEdits(
      corners: old.corners,
      shapeKey: old.shapeKey,
      degrees: old.degrees ?? 0,
      isFlipped: old.isFlipped != flip,
      filterStrength: old.filterStrength,
    );
    final int quarter = (row.rotationQuarterTurns + turns) % 4;
    final String key = filterKey ?? row.filterKey;
    // The shape on screen stays: only the user's change may be seen.
    final bool lies = row.rotationQuarterTurns.isOdd;
    final double ratio = row.widthPx <= 0 || row.heightPx <= 0
        ? 0
        : lies
        ? row.heightPx / row.widthPx
        : row.widthPx / row.heightPx;
    final FlatPage flat;
    try {
      flat = await _engine
          .flatten(
            FlattenRequest(
              source: ImageSource.file(
                vault.absoluteFile(row.originalRelPath).path,
              ),
              corners:
                  edits.corners ??
                  const <PagePoint>[
                    (x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1), //
                  ],
              target: ScanTarget(
                math.max(1600, math.max(row.widthPx, row.heightPx)),
              ),
              shape: ratio > 0 ? PageShape.fixed(ratio) : PageShape.automatic,
              degrees: edits.degrees,
              quarterTurns: quarter,
              isFlipped: edits.isFlipped,
              look: PageLook(
                ScanFilter.values
                    .firstWhere(
                      (ScanFilter f) => f.key == key,
                      orElse: () => ScanFilter.original,
                    )
                    .pageFilter,
                strength: edits.filterStrength,
              ),
              priority: ScanPriority.visible,
            ),
          )
          .result;
    } on ScanException catch (e) {
      throw AppException(
        e.failure == ScanFailure.damaged || e.failure == ScanFailure.unreadable
            ? const AppFailure.invalidData()
            : const AppFailure.unknown(),
      );
    }

    final PageImageStore store = PageImageStore(vault);
    final String fileId = _ids.nextId();
    final List<String> written = <String>[];
    try {
      final String processed = await store.saveProcessed(
        documentId,
        fileId,
        flat.jpeg,
      );
      written.add(processed);
      String? small;
      try {
        final Uint8List jpeg =
            (await _engine
                    .load(
                      LoadRequest(
                        source: ImageSource.bytes(flat.jpeg),
                        target: ScanTarget.thumbnail,
                      ),
                    )
                    .result)
                .jpeg;
        small = await store.saveThumbnail(documentId, fileId, jpeg);
        written.add(small);
      } on ScanException {
        // Made again when it is shown.
      }
      final int originalBytes = await vault.lengthOf(row.originalRelPath) ?? 0;
      await _db.transaction<void>(() async {
        await _db.pagesDao.updateProcessed(
          pageId,
          processedRelPath: processed,
          thumbRelPath: small,
          widthPx: flat.width,
          heightPx: flat.height,
          sizeBytes: originalBytes + flat.jpeg.length,
        );
        await _db.pagesDao.setEdits(
          pageId,
          quarterTurns: quarter,
          filterKey: key,
          edits: edits,
        );
      });
    } on Object {
      if (written.isNotEmpty) await vault.deleteMany(written);
      rethrow;
    }
    await vault.deleteMany(<String>[
      if (row.processedRelPath != null) row.processedRelPath!,
      if (row.thumbRelPath != null) row.thumbRelPath!,
    ]);
  }
}
