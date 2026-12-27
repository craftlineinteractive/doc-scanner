import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;

import '../../../core/errors/app_failure.dart';
import '../../../core/platform/device_files.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/utils/id_generator.dart';
import '../../document_viewer/domain/stored_pages.dart';
import '../../home/domain/library_types.dart';
import '../domain/document_exporter.dart';
import '../domain/export_format.dart';
import '../domain/export_options.dart';
import '../domain/pdf_page_layout.dart';
import '../domain/file_name_validator.dart';
import 'pdf_writer.dart';

/// Makes the files page by page in `share/` of the app's cache folder.
class FileDocumentExporter implements DocumentExporter {
  FileDocumentExporter({
    required this._pages,
    required this._engine,
    required this._device,
    required this._cacheDir,
    this._toPng = _encodePng,
  });

  final StoredPages _pages;
  final ScanEngine _engine;
  final DeviceFiles _device;
  final Future<Directory> Function() _cacheDir;
  final Future<Uint8List> Function(Uint8List jpeg) _toPng;

  Future<Directory> _root() async =>
      Directory(p.join((await _cacheDir()).path, 'share'));

  @override
  Future<ExportedFiles> make(
    ExportRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    final ExportOptions options = request.options;
    if (options.format == ExportFormat.word ||
        options.format == ExportFormat.txt) {
      throw ExportNotPossible(
        '${options.format.label} files need text recognition, which is coming '
        'later. Choose PDF, JPG or PNG.',
      );
    }
    if (options.format == ExportFormat.pdf && options.passwordEnabled) {
      // Never hand out an open file the user believes to be protected.
      throw const ExportNotPossible(
        'Password protection does not work yet. Turn it off to export now.',
      );
    }
    await clearOld();
    final Directory folder = Directory(
      p.join((await _root()).path, IdGenerator().nextId()),
    );
    try {
      final List<StoredPage> pages = <StoredPage>[
        for (final String id in request.documentIds) ...await _pages.of(id),
      ];
      if (pages.isEmpty) throw const AppException(AppFailure.notFound());
      await folder.create(recursive: true);
      final String name = _nameOf(options, request.title);
      void step(int done) {
        cancel?.throwIfCancelled();
        onProgress?.call(done, pages.length);
      }

      step(0);
      final List<String> paths = options.format == ExportFormat.pdf
          ? <String>[await _pdf(pages, options, folder, name, step)]
          : options.mergePagesIntoLongImage && pages.length > 1
          ? <String>[await _long(pages, options, folder, name, step)]
          : await _images(pages, options, folder, name, step);
      int bytes = 0;
      for (final String path in paths) {
        bytes += await File(path).length();
      }
      return ExportedFiles(
        paths: paths,
        mime: switch (options.format) {
          ExportFormat.pdf => 'application/pdf',
          ExportFormat.png => 'image/png',
          _ => 'image/jpeg',
        },
        bytes: bytes,
        pageCount: pages.length,
      );
    } on Object catch (error, stack) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } on FileSystemException {
        // Removed by the next clean-up.
      }
      if (error is ExportNotPossible || error is AppException) rethrow;
      if (error is DeviceFilesException) {
        throw ExportNotPossible(
          error.problem == DeviceFilesProblem.tooLarge
              ? 'These pages are too long for one picture. Export them as '
                    'single pictures or as a PDF.'
              : 'The picture could not be made.',
        );
      }
      throw AppException(failureFromError(error, stack));
    }
  }

  @override
  Future<ExportedFiles> picture(Uint8List png, String name) async {
    await clearOld();
    try {
      final Directory folder = Directory(
        p.join((await _root()).path, IdGenerator().nextId()),
      );
      await folder.create(recursive: true);
      final File file = File(p.join(folder.path, '$name.png'));
      await file.writeAsBytes(png);
      return ExportedFiles(
        paths: <String>[file.path],
        mime: 'image/png',
        bytes: png.length,
        pageCount: 1,
      );
    } on FileSystemException catch (e, s) {
      throw AppException(failureFromError(e, s));
    }
  }

  Future<String> _pdf(
    List<StoredPage> pages,
    ExportOptions options,
    Directory folder,
    String name,
    void Function(int done) step,
  ) async {
    final String path = p.join(folder.path, '$name.pdf');
    final PdfWriter pdf = await PdfWriter.open(File(path), title: name);
    bool isDone = false;
    try {
      for (int i = 0; i < pages.length; i++) {
        final Uint8List jpeg = await _jpeg(
          pages[i],
          i,
          switch (options.quality) {
            ExportQuality.high => null,
            // About 150 and 105 dots per inch on A4.
            ExportQuality.medium => const ScanTarget(1754, quality: 80),
            ExportQuality.low => const ScanTarget(1240, quality: 65),
          },
        );
        await pdf.addPage(
          jpeg,
          (int w, int h) => PdfPageLayout.of(w, h, options),
        );
        step(i + 1);
      }
      await pdf.finish();
      isDone = true;
    } finally {
      if (!isDone) await pdf.abandon();
    }
    return path;
  }

  Future<List<String>> _images(
    List<StoredPage> pages,
    ExportOptions options,
    Directory folder,
    String name,
    void Function(int done) step,
  ) async {
    final bool isPng = options.format == ExportFormat.png;
    final int digits = '${pages.length}'.length;
    final List<String> paths = <String>[];
    for (int i = 0; i < pages.length; i++) {
      final StoredPage page = pages[i];
      final int own = page.width > page.height ? page.width : page.height;
      final int side = switch (options.imageResolution) {
        ExportResolution.original => own,
        ExportResolution.high => 2480,
        ExportResolution.medium => 1600,
      };
      final bool isSame = side >= own;
      final Uint8List jpeg = await _jpeg(
        page,
        i,
        isSame && (isPng || options.imageQuality >= 92)
            ? null
            : ScanTarget(
                own > 0 && isSame ? own : side,
                quality: isPng ? 98 : options.imageQuality,
              ),
      );
      final String number = pages.length == 1
          ? ''
          : ' ${'${i + 1}'.padLeft(digits, '0')}';
      final String path = p.join(
        folder.path,
        '$name$number${options.format.dotExtension}',
      );
      await File(path).writeAsBytes(isPng ? await _toPng(jpeg) : jpeg);
      paths.add(path);
      step(i + 1);
    }
    return paths;
  }

  Future<String> _long(
    List<StoredPage> pages,
    ExportOptions options,
    Directory folder,
    String name,
    void Function(int done) step,
  ) async {
    final String path = p.join(
      folder.path,
      '$name${options.format.dotExtension}',
    );
    await _device.joinImages(
      <String>[for (final StoredPage page in pages) page.path],
      path,
      width: switch (options.imageResolution) {
        ExportResolution.original =>
          pages
              .map((StoredPage page) => page.width)
              .reduce((int a, int b) => a > b ? a : b),
        ExportResolution.high => 1754,
        ExportResolution.medium => 1130,
      },
      png: options.format == ExportFormat.png,
      quality: options.imageQuality,
    );
    step(pages.length);
    return path;
  }

  /// The stored picture itself without a [target]. It was made by the engine,
  /// so it holds no camera data or location.
  Future<Uint8List> _jpeg(
    StoredPage page,
    int index,
    ScanTarget? target,
  ) async {
    try {
      if (target == null) return await File(page.path).readAsBytes();
      return (await _engine
              .load(
                LoadRequest(
                  source: ImageSource.file(page.path),
                  target: target,
                ),
              )
              .result)
          .jpeg;
    } on ScanException {
      throw ExportNotPossible('Page ${index + 1} cannot be read.');
    } on PathNotFoundException {
      throw ExportNotPossible('Page ${index + 1} is missing.');
    }
  }

  static String _nameOf(ExportOptions options, String title) {
    String name = options.fileName.trim();
    if (name.toLowerCase().endsWith(options.format.dotExtension)) {
      name = name.substring(
        0,
        name.length - options.format.dotExtension.length,
      );
    }
    name = FileNameValidator.sanitizeInitial(name.isEmpty ? title : name);
    // A leading dot would hide the file.
    name = name.replaceFirst(RegExp(r'^[.\s]+'), '').trim();
    return name.isEmpty ? 'Document' : name;
  }

  @override
  Future<void> clearOld({Duration olderThan = const Duration(hours: 1)}) async {
    // Another app may still be reading what was just shared.
    final DateTime limit = DateTime.now().subtract(olderThan);
    try {
      final Directory root = await _root();
      if (!await root.exists()) return;
      await for (final FileSystemEntity e in root.list(followLinks: false)) {
        if ((await e.stat()).modified.isBefore(limit)) {
          await e.delete(recursive: true);
        }
      }
    } on FileSystemException {
      // Tried again with the next export.
    }
  }
}

Future<Uint8List> _encodePng(Uint8List jpeg) async {
  final ui.Codec codec = await ui.instantiateImageCodec(jpeg);
  try {
    final ui.Image image = (await codec.getNextFrame()).image;
    try {
      final ByteData? png = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (png == null) throw const AppException(AppFailure.unknown());
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
