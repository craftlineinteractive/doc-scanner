import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/storage/page_image_store.dart';
import '../../../core/storage/vault.dart';
import '../../../core/storage/vault_layout.dart';
import '../../../core/utils/id_generator.dart';
import '../../home/domain/library_repository.dart';
import '../../home/domain/library_types.dart';
import '../application/page_renderer.dart';
import '../domain/document_namer.dart';
import '../domain/scan_page.dart';
import '../domain/scan_saver.dart';

/// Writes the files of every page first and the rows last, in one database
/// transaction. Until then nobody can see the document; a failure removes the
/// files again, and a crash leaves them for [settle].
class DatabaseScanSaver implements ScanSaver {
  DatabaseScanSaver({
    required this._library,
    required this._vault,
    required this._engine,
    IdGenerator? ids,
  }) : _ids = ids ?? IdGenerator();

  final LibraryRepository _library;
  final Future<Vault> Function() _vault;
  final ScanEngine _engine;
  final IdGenerator _ids;

  @override
  Future<ScanDocument> save(
    SaveRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    final Vault vault = await _vault();
    final PageImageStore store = PageImageStore(vault);
    final List<LibraryPageInput> rows = <LibraryPageInput>[];
    final List<String> written = <String>[];
    final PageRenderer renderer = PageRenderer(_engine);
    final String? wanted = request.addTo;
    final String? addTo =
        wanted != null && await _library.getDocument(wanted) != null
        ? wanted
        : null;
    try {
      cancel?.throwIfCancelled();
      final Map<String, ScanFailure> failed = await renderer.run(
        request.pages,
        request.size,
        onPage: (ScanPage page, FlatPage flat) async {
          rows.add(
            await _writePage(
              vault,
              store,
              addTo ?? request.id,
              // Its name tells later whether this save was finished.
              rows.isEmpty ? request.id : _ids.nextId(),
              page,
              flat,
              written,
            ),
          );
        },
        onProgress: (int done, int all) {
          onProgress?.call(done, all);
          if (cancel?.isCancelled ?? false) renderer.cancel();
        },
      );
      if (failed.isNotEmpty) {
        final int at = request.pages.indexWhere(
          (ScanPage page) => failed.containsKey(page.id),
        );
        throw PageNotSaved(at + 1, failed[request.pages[at].id]!);
      }
      cancel?.throwIfCancelled();
      if (rows.isEmpty) throw const AppException(AppFailure.invalidData());
      return addTo == null
          ? await _createRows(request, rows)
          : await _library.addPages(addTo, rows);
    } on Object catch (error, stack) {
      if (await _settled(request.id, addTo)) {
        final ScanDocument? done = await _library.getDocument(
          addTo ?? request.id,
        );
        if (done != null) return done;
      }
      if (addTo != null) {
        try {
          await vault.deleteMany(written);
        } on Object {
          AppLogger.instance.w('Files of an unfinished save were left behind');
        }
      }
      if (error is PageNotSaved || error is AppException) rethrow;
      if (error is ScanException && error.failure == ScanFailure.cancelled) {
        throw const AppException(AppFailure.cancelled());
      }
      throw AppException(failureFromError(error, stack));
    }
  }

  Future<LibraryPageInput> _writePage(
    Vault vault,
    PageImageStore store,
    String docId,
    String pageId,
    ScanPage page,
    FlatPage flat,
    List<String> written,
  ) async {
    final File photo = File(page.photo!.path);
    final String ext = p.extension(photo.path).toLowerCase();
    final String original = VaultLayout.pageOriginal(
      docId,
      pageId,
      kAllowedPageExtensions.contains(ext.replaceFirst('.', ''))
          ? ext.substring(1)
          : 'jpg',
    );
    final int photoBytes = await photo.length();
    written.add(original);
    await vault.writeStream(
      original,
      photo.openRead(),
      expectedBytes: photoBytes,
    );
    written.add(VaultLayout.pageProcessed(docId, pageId));
    final String processed = await store.saveProcessed(
      docId,
      pageId,
      flat.jpeg,
    );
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
      written.add(VaultLayout.pageThumb(docId, pageId));
      small = await store.saveThumbnail(docId, pageId, jpeg);
    } on ScanException {
      // The library makes a missing one when it is shown.
    }
    return LibraryPageInput(
      originalRelPath: original,
      processedRelPath: processed,
      thumbRelPath: small,
      widthPx: flat.width,
      heightPx: flat.height,
      sizeBytes: photoBytes + flat.jpeg.length,
      rotationQuarterTurns: page.rotationQuarterTurns,
      filterKey: page.filter.key,
      edits: page.edits,
    );
  }

  Future<ScanDocument> _createRows(
    SaveRequest request,
    List<LibraryPageInput> rows,
  ) async {
    // The folder may have been deleted while the user was scanning.
    final String? wanted = request.folderId;
    final String? folder =
        wanted != null && await _library.getFolder(wanted) != null
        ? wanted
        : null;
    for (int attempt = 0; ; attempt++) {
      final List<ScanDocument> there = await _library.listDocuments(
        folderId: folder,
        rootOnly: folder == null,
      );
      try {
        return await _library.createDocumentFromPageFiles(
          id: request.id,
          title: freeDocumentName(
            usableDocumentName(request.name),
            there.map((ScanDocument d) => d.title),
          ),
          folderId: folder,
          pages: rows,
        );
      } on AppException catch (e) {
        // Somebody took the name in between.
        if (e.failure is! ValidationFailure || attempt >= 3) rethrow;
      }
    }
  }

  @override
  Future<bool> settle(String id, {String? addTo}) async {
    if (!VaultLayout.isValidHexId(id)) return false;
    if (addTo != null) {
      final List<LibraryPageRecord> there = await _library.listPages(addTo);
      if (there.any((LibraryPageRecord r) => r.originalRelPath.contains(id))) {
        return true;
      }
      // Files without a row go with the regular clean-up of the storage.
      // The pages may have become a document of their own; see below.
    }
    // Rows first, also of a document in the Trash: files are only removed when
    // it is certain that nothing points to them.
    if ((await _library.listPages(id)).isNotEmpty) return true;
    await _remove(await _vault(), id);
    return false;
  }

  /// [settle] after a failure, which must not hide the failure itself.
  Future<bool> _settled(String id, String? addTo) async {
    try {
      return await settle(id, addTo: addTo);
    } on Object {
      return false;
    }
  }

  Future<void> _remove(Vault vault, String id) async {
    try {
      await vault.deleteDocumentDir(id);
    } on Object {
      AppLogger.instance.w('Files of an unfinished save were left behind');
    }
  }
}
