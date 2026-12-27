import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/platform/device_files.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/features/document_viewer/domain/stored_pages.dart';
import 'package:docscanner/features/export/data/file_document_exporter.dart';
import 'package:docscanner/features/export/domain/document_exporter.dart';
import 'package:docscanner/features/export/domain/export_format.dart';
import 'package:docscanner/features/export/domain/export_options.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/import_export/data/pdfium_reader.dart';
import 'package:docscanner/features/import_export/domain/pdf_pages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:pdfrx/pdfrx.dart' show Pdfrx;

import '../support/fake_device_files.dart';

class _Pages implements StoredPages {
  final Map<String, List<StoredPage>> docs = <String, List<StoredPage>>{};
  @override
  Future<List<StoredPage>> of(String documentId) async => docs[documentId]!;
  @override
  Future<void> move(String documentId, int from, int to) async {}
  @override
  Future<void> change(
    String documentId,
    String pageId, {
    int turns = 0,
    bool flip = false,
    String? filterKey,
  }) async {}
}

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  @override
  void cancel() {}
}

/// Makes pictures smaller, as the real engine does.
class _Engine implements ScanEngine {
  @override
  ScanTask<EngineImage> load(LoadRequest request) {
    final img.Image from = img.decodeJpg(
      File((request.source as FileImageSource).path).readAsBytesSync(),
    )!;
    final int long = from.width > from.height ? from.width : from.height;
    final double s = request.target.longSide >= long
        ? 1
        : request.target.longSide / long;
    final img.Image to = img.copyResize(
      from,
      width: (from.width * s).round(),
      height: (from.height * s).round(),
    );
    return _Task<EngineImage>(
      Future<EngineImage>.value(
        EngineImage(
          jpeg: img.encodeJpg(to, quality: request.target.quality),
          width: to.width,
          height: to.height,
          sourceFormat: ScanImageFormat.jpeg,
          sourceWidth: from.width,
          sourceHeight: from.height,
          timings: const <StageTiming>[],
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late _Pages pages;
  late FakeDeviceFiles device;
  late FileDocumentExporter exporter;

  setUp(() {
    root = Directory.systemTemp.createTempSync('export_test');
    Pdfrx.cacheDirectoryPath = root.path;
    pages = _Pages();
    device = FakeDeviceFiles();
    exporter = FileDocumentExporter(
      pages: pages,
      engine: _Engine(),
      device: device,
      cacheDir: () async => root,
      toPng: (Uint8List jpeg) async => img.encodePng(img.decodeJpg(jpeg)!),
    );
    // Page n is n * 60 in red; the second one lies.
    pages.docs['a'] = <StoredPage>[
      for (int i = 0; i < 3; i++)
        StoredPage(
          id: '$i',
          path: (File('${root.path}/p$i.jpg')
                ..writeAsBytesSync(
                  testJpeg(
                    i == 1 ? 2800 : 2000,
                    i == 1 ? 2000 : 2800,
                    r: (i + 1) * 60,
                    g: 10,
                    b: 10,
                  ),
                ))
              .path,
          filterKey: 'original',
          width: i == 1 ? 2800 : 2000,
          height: i == 1 ? 2000 : 2800,
        ),
    ];
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ExportedFiles> make(
    ExportOptions options, {
    List<String> ids = const <String>['a'],
    CancellationToken? cancel,
    void Function(int, int)? onProgress,
  }) => exporter.make(
    ExportRequest(documentIds: ids, title: 'My scan', options: options),
    cancel: cancel,
    onProgress: onProgress,
  );
  List<FileSystemEntity> left() => Directory('${root.path}/share').existsSync()
      ? Directory('${root.path}/share').listSync()
      : <FileSystemEntity>[];

  test('a PDF opens again with the right pages, order, size and paper', () async {
    final List<int> steps = <int>[];
    final ExportedFiles out = await make(
      const ExportOptions(fileName: 'Bill ગુજરાતી', margin: ExportMargin.none),
      onProgress: (int done, _) => steps.add(done),
    );
    expect(steps, <int>[0, 1, 2, 3]);
    expect(out.paths.single, endsWith('Bill_ગુજરાતી.pdf'));
    expect(out.bytes, File(out.paths.single).lengthSync());
    final String text = String.fromCharCodes(
      File(out.paths.single).readAsBytesSync(),
    );
    // Not enlarged, not packed again, and nothing about the camera.
    expect('/Width 2800'.allMatches(text), hasLength(1));
    expect(text, isNot(contains('Exif')));

    final PdfPages pdf = await const PdfiumReader().open(out.paths.single);
    expect(pdf.count, 3);
    for (int i = 0; i < 3; i++) {
      final PdfPagePixels p = await pdf.draw(i, 200);
      expect(p.width > p.height, i == 1, reason: 'paper follows the page');
      final int mid = (p.height ~/ 2 * p.width + p.width ~/ 2) * 4;
      expect(p.bgra[mid + 2], closeTo((i + 1) * 60, 6));
      expect(p.width / p.height, closeTo(i == 1 ? 1.414 : 0.707, 0.01));
    }
    await pdf.close();
  });

  test('page size, margin, direction and quality do what they say', () async {
    int sizeBefore = 1 << 40;
    for (final ExportQuality q in <ExportQuality>[
      ExportQuality.high, ExportQuality.medium, ExportQuality.low, //
    ]) {
      final ExportedFiles out = await make(
        ExportOptions(
          quality: q,
          pageSize: ExportPageSize.letter,
          orientation: ExportOrientation.landscape,
          margin: ExportMargin.large,
        ),
      );
      expect(out.bytes, lessThan(sizeBefore));
      sizeBefore = out.bytes;
      final PdfPages pdf = await const PdfiumReader().open(out.paths.single);
      final PdfPagePixels p = await pdf.draw(0, 792);
      expect((p.width, p.height), (792, 612));
      int at(int x, int y) => p.bgra[(y * p.width + x) * 4];
      expect(at(396, 20), 255, reason: 'margin');
      expect(at(396, 306), lessThan(40), reason: 'page');
      await pdf.close();
    }
  });

  test('100 pages are written one by one and open again', () async {
    pages.docs['long'] = <StoredPage>[
      for (int i = 0; i < 100; i++) pages.docs['a']![i % 3],
    ];
    final ExportedFiles out = await make(
      const ExportOptions(),
      ids: <String>['long'],
    );
    final PdfPages pdf = await const PdfiumReader().open(out.paths.single);
    expect(pdf.count, 100);
    expect((await pdf.draw(99, 50)).height, 50);
    await pdf.close();
  });

  test('pictures: names in order, size and format as chosen', () async {
    final ExportedFiles jpg = await make(
      const ExportOptions(
        format: ExportFormat.jpg,
        fileName: '../x/y:z',
        imageResolution: ExportResolution.medium,
        imageQuality: 60,
      ),
    );
    expect(jpg.paths, hasLength(3));
    expect(jpg.paths.first, endsWith('_x_y_z 1.jpg'));
    expect(File(jpg.paths.first).parent.parent.path, endsWith('share'));
    expect(img.decodeJpg(File(jpg.paths[1]).readAsBytesSync())!.width, 1600);
    final ExportedFiles png = await make(
      const ExportOptions(format: ExportFormat.png),
    );
    expect(png.mime, 'image/png');
    final img.Image p = img.decodePng(File(png.paths[2]).readAsBytesSync())!;
    expect((p.width, p.height), (2000, 2800));
    expect(p.getPixel(5, 5).r, closeTo(180, 4));
    final ExportedFiles long = await make(
      const ExportOptions(
        format: ExportFormat.jpg,
        mergePagesIntoLongImage: true,
      ),
    );
    expect(long.paths, hasLength(1));
    expect(device.given.single.$1, 'join 2800');
    expect(device.given.single.$2, hasLength(3));
  });

  test('failures and cancel leave no file; never an open "protected" PDF', () async {
    await expectLater(
      make(const ExportOptions(passwordEnabled: true, password: 'x')),
      throwsA(isA<ExportNotPossible>()),
    );
    await expectLater(
      make(const ExportOptions(format: ExportFormat.txt)),
      throwsA(isA<ExportNotPossible>()),
    );
    File(pages.docs['a']![1].path).deleteSync();
    await expectLater(
      make(const ExportOptions()),
      throwsA(
        isA<ExportNotPossible>().having(
          (ExportNotPossible e) => e.message,
          'message',
          contains('Page 2'),
        ),
      ),
    );
    pages.docs['a']!.removeAt(1);
    final CancellationToken token = CancellationToken();
    await expectLater(
      make(
        const ExportOptions(format: ExportFormat.jpg),
        cancel: token,
        onProgress: (int done, _) => done == 1 ? token.cancel() : null,
      ),
      throwsA(isA<AppException>()),
    );
    device.problem = DeviceFilesProblem.tooLarge;
    await expectLater(
      make(
        const ExportOptions(
          format: ExportFormat.png,
          mergePagesIntoLongImage: true,
        ),
      ),
      throwsA(isA<ExportNotPossible>()),
    );
    expect(left(), isEmpty);
  });

  test('old exports are removed, fresh ones stay for the other app', () async {
    final ExportedFiles one = await make(const ExportOptions());
    await make(const ExportOptions());
    expect(left(), hasLength(2));
    await exporter.clearOld(olderThan: Duration.zero);
    expect(left(), isEmpty);
    expect(File(one.paths.single).existsSync(), isFalse);
  });
}
