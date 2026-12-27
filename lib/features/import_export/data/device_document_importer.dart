import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/platform/device_files.dart';
import '../../../core/scan_engine/domain/edges/page_edges.dart';
import '../../../core/scan_engine/domain/image_header.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../home/domain/library_types.dart';
import '../../scan_review/domain/crop_quad.dart';
import '../../scan_review/domain/page_photo.dart';
import '../../scan_review/domain/scan_filter.dart';
import '../../scan_review/domain/scan_page.dart';
import '../../scan_review/domain/scan_saver.dart';
import '../domain/document_importer.dart';
import '../domain/import_rules.dart';
import '../domain/pdf_pages.dart';

const int _maxFileBytes = 200 * 1024 * 1024;

/// Reads files into a private folder, checks what they really are and saves
/// them like a scan, so an import is all or nothing as well.
class DeviceDocumentImporter implements DocumentImporter {
  DeviceDocumentImporter({
    required this._device,
    required this._engine,
    required this._pdf,
    required this._saver,
    required this._cacheDir,
  });

  final DeviceFiles _device;
  final ScanEngine _engine;
  final PdfReader _pdf;
  final ScanSaver _saver;
  final Future<Directory> Function() _cacheDir;

  @override
  Future<ScanDocument> import(
    AcceptedImport item,
    ImportSettings settings, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    final String id = IdGenerator().nextId();
    final Directory root = Directory(
      p.join((await _cacheDir()).path, 'import'),
    );
    final Directory folder = Directory(p.join(root.path, id));
    try {
      cancel?.throwIfCancelled();
      // Whatever a stopped import left behind; only one runs at a time.
      if (await root.exists()) await root.delete(recursive: true);
      await folder.create(recursive: true);
      final File file = File(p.join(folder.path, 'file'));
      await _device.copyIn(item.id, file.path, maxBytes: _maxFileBytes);
      cancel?.throwIfCancelled();
      final List<ScanPage> pages;
      final bool isPdf = await _isPdf(file);
      if (isPdf) {
        pages = await _pdfPages(file, folder, settings, onProgress, cancel);
      } else {
        pages = <ScanPage>[
          await _picture(file, IdGenerator().nextId(), folder.path, settings),
        ];
      }
      return await _saver.save(
        SaveRequest(
          id: id,
          name: item.finalTitle,
          pages: pages,
          folderId: settings.folderId,
          size: settings.size,
        ),
        cancel: cancel,
        // Drawing the pages of a PDF was the first half.
        onProgress: (int done, int all) => isPdf
            ? onProgress?.call(all + done, all * 2)
            : onProgress?.call(done, all),
      );
    } on Object catch (error, stack) {
      throw _problem(error, stack);
    } finally {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } on FileSystemException {
        // Removed with the next import.
      }
    }
  }

  @override
  Future<ScanPage> photo(
    PickedFile file,
    String id,
    String path,
    ImportSettings settings,
  ) async {
    final Directory folder = Directory(
      p.join((await _cacheDir()).path, 'import_photo'),
    );
    try {
      await folder.create(recursive: true);
      final File copy = File(p.join(folder.path, id));
      await _device.copyIn(file.uri, copy.path, maxBytes: _maxFileBytes);
      if (await _isPdf(copy)) {
        throw const ImportNotPossible('Choose a picture here, not a PDF');
      }
      final ScanPage page = await _picture(copy, id, folder.path, settings);
      await File(page.photo!.path).copy(path);
      return page;
    } on Object catch (error, stack) {
      throw _problem(error, stack);
    } finally {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } on FileSystemException {
        // Overwritten next time.
      }
    }
  }

  Future<bool> _isPdf(File file) async {
    final RandomAccessFile raf = await file.open();
    try {
      // The mark may follow a few other bytes.
      return String.fromCharCodes(await raf.read(1024)).contains('%PDF-');
    } finally {
      await raf.close();
    }
  }

  /// A picture as a page, converted first when only Android can read it.
  Future<ScanPage> _picture(
    File file,
    String id,
    String folder,
    ImportSettings settings,
  ) async {
    File use = file;
    ImageHeader header;
    try {
      header = await _engine.inspect(ImageSource.file(file.path));
    } on ScanException catch (e) {
      if (e.failure != ScanFailure.needsPlatformDecoder &&
          e.failure != ScanFailure.unsupportedFormat &&
          e.failure != ScanFailure.unsupportedColour) {
        rethrow;
      }
      use = File(p.join(folder, '$id.converted'));
      try {
        await _device.toJpeg(file.path, use.path, longSide: 5000);
      } on DeviceFilesException catch (d) {
        if (d.problem == DeviceFilesProblem.unsupported) {
          throw const ImportNotPossible(
            'This Android version cannot read this picture type',
          );
        }
        rethrow;
      }
      header = await _engine.inspect(ImageSource.file(use.path));
    }
    // The saver keeps the original under its true type.
    use = await use.rename(
      p.join(
        folder,
        '$id.${switch (header.format) {
          ScanImageFormat.png => 'png',
          ScanImageFormat.webp => 'webp',
          _ => 'jpg',
        }}',
      ),
    );

    PageEdges? edges;
    if (settings.autoCrop) {
      edges =
          (await _engine
                  .findEdges(EdgeRequest(source: ImageSource.file(use.path)))
                  .result)
              .edges;
      if (!edges.isSure) edges = null;
    }
    return _page(
      id,
      PagePhoto(
        path: use.path,
        corners: edges?.corners ?? PageEdges.defaultFrame,
        // A whole picture is not turned either.
        degrees: edges == null ? 0 : null,
        focal: header.focal,
      ),
      edges == null ? ScanFilter.original : settings.filter,
    );
  }

  static ScanPage _page(String id, PagePhoto photo, ScanFilter filter) =>
      ScanPage(
        id: id,
        variant: MockDocumentVariant.invoice,
        filter: filter,
        crop: const CropQuad.standard(),
        photo: photo,
      );

  Future<List<ScanPage>> _pdfPages(
    File file,
    Directory folder,
    ImportSettings settings,
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  ) async {
    final PdfPages pdf = await _pdf.open(file.path);
    try {
      if (pdf.count > kMaxImportPdfPages) {
        throw const ImportNotPossible(
          'More than $kMaxImportPdfPages pages. Split the PDF first',
        );
      }
      final List<ScanPage> pages = <ScanPage>[];
      for (int i = 0; i < pdf.count; i++) {
        cancel?.throwIfCancelled();
        onProgress?.call(i, pdf.count * 2);
        final String id = IdGenerator().nextId();
        final String path = p.join(folder.path, '$id.jpg');
        final ({Uint8List bgra, int width, int height}) drawn = await pdf.draw(
          i,
          settings.size.longSide,
        );
        await _device.encodePixels(drawn.bgra, drawn.width, drawn.height, path);
        pages.add(
          _page(
            id,
            PagePhoto(path: path, corners: PageEdges.defaultFrame, degrees: 0),
            ScanFilter.original,
          ),
        );
      }
      return pages;
    } finally {
      await pdf.close();
    }
  }

  static Exception _problem(Object error, StackTrace stack) => switch (error) {
    ImportNotPossible() || AppException() => error as Exception,
    PdfIsLocked() => const ImportNotPossible(
      'Protected with a password. Remove the password first',
    ),
    PdfIsDamaged() => const ImportNotPossible('The PDF is damaged'),
    PageNotSaved(:final int number) => ImportNotPossible(
      'Page $number cannot be read',
    ),
    ScanException(:final ScanFailure failure) => switch (failure) {
      ScanFailure.cancelled => const AppException(AppFailure.cancelled()),
      ScanFailure.tooLarge => const ImportNotPossible(
        'The picture is too large',
      ),
      ScanFailure.unsupportedFormat || ScanFailure.unsupportedColour =>
        const ImportNotPossible('Unsupported file type'),
      _ => const ImportNotPossible('The file is damaged'),
    },
    DeviceFilesException(:final DeviceFilesProblem problem) =>
      switch (problem) {
        DeviceFilesProblem.full => const AppException(AppFailure.storageFull()),
        DeviceFilesProblem.tooLarge => const ImportNotPossible(
          'File is larger than 200 MB',
        ),
        DeviceFilesProblem.denied => const ImportNotPossible(
          'The other app did not allow reading it',
        ),
        _ => const ImportNotPossible('The file cannot be read'),
      },
    _ => AppException(failureFromError(error, stack)),
  };
}
