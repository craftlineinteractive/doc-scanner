import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/platform/device_files.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/features/export/data/pdf_writer.dart';
import 'package:docscanner/features/export/domain/export_options.dart';
import 'package:docscanner/features/export/domain/pdf_page_layout.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/import_export/application/import_providers.dart';
import 'package:docscanner/features/import_export/data/device_document_importer.dart';
import 'package:docscanner/features/import_export/data/pdfium_reader.dart';
import 'package:docscanner/features/import_export/domain/document_importer.dart';
import 'package:docscanner/features/import_export/domain/import_rules.dart';
import 'package:docscanner/features/scan_review/domain/scan_filter.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:docscanner/features/scan_review/domain/scan_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:pdfrx/pdfrx.dart' show Pdfrx;

import '../support/fake_device_files.dart';

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  @override
  void cancel() {}
}

/// Looks at the first bytes only. A picture 50 wide shows a clear page.
class _Engine implements ScanEngine {
  @override
  Future<ImageHeader> inspect(ImageSource source) async {
    final Uint8List b = File(
      (source as FileImageSource).path,
    ).readAsBytesSync();
    if (utf8.decode(b, allowMalformed: true).startsWith('HEIC')) {
      throw const ScanException(ScanFailure.needsPlatformDecoder);
    }
    if (b.length < 4) throw const ScanException(ScanFailure.damaged);
    final bool isPng = b[0] == 0x89;
    if (!isPng && b[0] != 0xFF) {
      throw const ScanException(ScanFailure.unsupportedFormat);
    }
    final img.Image i = img.decodeImage(b)!;
    return ImageHeader(
      format: isPng ? ScanImageFormat.png : ScanImageFormat.jpeg,
      width: i.width,
      height: i.height,
      byteLength: b.length,
    );
  }

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) {
    final img.Image i = img.decodeImage(
      File((request.source as FileImageSource).path).readAsBytesSync(),
    )!;
    final bool isSure = i.width == 50;
    return _Task<EdgeFinding>(
      Future<EdgeFinding>.value(
        EdgeFinding(
          edges: PageEdges(
            corners: const [
              (x: .1, y: .1), (x: .9, y: .1), (x: .9, y: .9), (x: .1, y: .9), //
            ],
            confidence: isSure ? 0.99 : 0.4,
            isSure: isSure,
            doubt: null,
            others: const <PageOutline>[],
          ),
          sourceWidth: i.width,
          sourceHeight: i.height,
          timings: const <StageTiming>[],
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Notes what it gets; files must exist at that moment.
class _Saver implements ScanSaver {
  final List<SaveRequest> got = <SaveRequest>[];
  final List<List<Uint8List>> photos = <List<Uint8List>>[];
  AppFailure? failure;

  @override
  Future<ScanDocument> save(
    SaveRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    if (failure != null) throw AppException(failure!);
    got.add(request);
    photos.add(<Uint8List>[
      for (final ScanPage p in request.pages)
        File(p.photo!.path).readAsBytesSync(),
    ]);
    onProgress?.call(request.pages.length, request.pages.length);
    return ScanDocument(
      id: request.id,
      title: request.name,
      pageCount: request.pages.length,
      sizeMb: 1,
      modifiedAt: DateTime(2026),
    );
  }

  @override
  Future<bool> settle(String id, {String? addTo}) async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late FakeDeviceFiles device;
  late _Saver saver;
  late DeviceDocumentImporter importer;

  setUp(() {
    root = Directory.systemTemp.createTempSync('import_test');
    Pdfrx.cacheDirectoryPath = root.path;
    device = FakeDeviceFiles();
    saver = _Saver();
    importer = DeviceDocumentImporter(
      device: device,
      engine: _Engine(),
      pdf: const PdfiumReader(),
      saver: saver,
      cacheDir: () async => Directory('${root.path}/cache'),
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  AcceptedImport file(String name, List<int> bytes) {
    final File f = File('${root.path}/$name')..writeAsBytesSync(bytes);
    return validateImportBatch(<ImportCandidate>[
      ImportCandidate(id: f.path, name: name, sizeMb: 1),
    ]).accepted.single;
  }

  Future<AcceptedImport> pdf(String name, int count) async {
    final File f = File('${root.path}/$name');
    final PdfWriter w = await PdfWriter.open(f, title: 'x');
    for (int i = 1; i <= count; i++) {
      await w.addPage(
        testJpeg(70, 99, r: i * 50, g: 20, b: 20),
        (int a, int b) => PdfPageLayout.of(
          a,
          b,
          const ExportOptions(margin: ExportMargin.none),
        ),
      );
    }
    await w.finish();
    return file(name, f.readAsBytesSync());
  }

  const ImportSettings settings = ImportSettings(
    filter: ScanFilter.vividLight,
    size: FullSizeCap.standard,
  );
  void nothingLeft() => expect(
    Directory('${root.path}/cache').existsSync()
        ? Directory(
            '${root.path}/cache',
          ).listSync(recursive: true).whereType<File>()
        : <File>[],
    isEmpty,
  );
  Matcher fails(String text) => throwsA(
    isA<ImportNotPossible>().having(
      (ImportNotPossible e) => e.reason,
      'reason',
      contains(text),
    ),
  );

  test('a clear page is cut out and filtered, another picture is left alone', () async {
    final Uint8List page = testJpeg(50, 70), holiday = testJpeg(60, 40);
    await importer.import(file('page.jpg', page), settings);
    await importer.import(file('holiday.jpg', holiday), settings);
    final ScanPage a = saver.got[0].pages.single;
    final ScanPage b = saver.got[1].pages.single;
    expect((a.filter, a.photo!.corners!.first.x), (ScanFilter.vividLight, .1));
    expect((b.filter, b.photo!.corners!.first.x), (ScanFilter.original, 0));
    expect(saver.photos[0].single, page, reason: 'the original is untouched');
    await importer.import(
      file('page2.jpg', page),
      const ImportSettings(autoCrop: false),
    );
    expect(saver.got[2].pages.single.photo!.corners!.first.x, 0);
    nothingLeft();
  });

  test('HEIC goes through the phone; a wrong name does not matter', () async {
    await importer.import(file('a.heic', utf8.encode('HEIC....')), settings);
    expect(saver.photos.single.single.sublist(0, 2), <int>[0xFF, 0xD8]);
    await importer.import(
      file('b.jpg', img.encodePng(img.Image(width: 9, height: 9))),
      settings,
    );
    expect(saver.got.last.pages.single.photo!.path, endsWith('.png'));
    nothingLeft();
  });

  test('every page of a PDF becomes a page, in order and in scan quality', () async {
    final List<(int, int)> steps = <(int, int)>[];
    final ScanDocument doc = await importer.import(
      await pdf('Contract.pdf', 4),
      settings,
      onProgress: (int d, int a) => steps.add((d, a)),
    );
    expect((doc.title, doc.pageCount), ('Contract', 4));
    for (int i = 0; i < 4; i++) {
      final img.Image p = img.decodeJpg(saver.photos.single[i])!;
      expect(p.height, 2400);
      expect(p.getPixel(p.width ~/ 2, 1200).r, closeTo((i + 1) * 50, 8));
    }
    expect(steps.first, (0, 8));
    expect(steps.last, (8, 8));
    nothingLeft();
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('bad files say why and leave nothing', () async {
    // Encrypted with a password that is not given; made with a dummy key.
    final String locked =
        '%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n'
        '2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj\n'
        '3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 9 9]>>endobj\n'
        '4 0 obj<</Filter/Standard/V 1/R 2/P -4'
        '/O<${'41' * 32}>/U<${'42' * 32}>>>endobj\n'
        'trailer<</Root 1 0 R/Encrypt 4 0 R/ID[<41><41>]/Size 5>>\n%%EOF';
    await expectLater(
      importer.import(file('l.pdf', ascii.encode(locked)), settings),
      fails('password'),
    );
    await expectLater(
      importer.import(file('d.pdf', ascii.encode('%PDF-1.4 rubbish')), settings),
      // On a Windows computer the PDF package calls every error a password
      // error; phones get the real one.
      fails(Platform.isWindows ? 'password' : 'PDF is damaged'),
    );
    await expectLater(
      importer.import(file('e.jpg', <int>[1]), settings),
      fails('damaged'),
    );
    await expectLater(
      importer.import(file('t.jpg', utf8.encode('just text')), settings),
      fails('cannot be read'),
    );
    device.problem = DeviceFilesProblem.tooLarge;
    await expectLater(
      importer.import(file('h.jpg', testJpeg(9, 9)), settings),
      fails('200 MB'),
    );
    expect(saver.got, isEmpty);
    nothingLeft();
  });

  test('a batch goes on after a bad file, and stops when full or cancelled', () async {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        productionDocumentImporterProvider.overrideWithValue(importer),
      ],
    );
    addTearDown(c.dispose);
    final ImportRunner runner = c.read(importRunnerProvider.notifier);
    final List<AcceptedImport> items = <AcceptedImport>[
      file('1.jpg', testJpeg(9, 9)),
      file('2.jpg', <int>[1]),
      file('3.jpg', testJpeg(9, 9)),
    ];
    final ImportReport some = await runner.run(
      items,
      cancel: CancellationToken(),
    );
    expect(some.saved.map((ScanDocument d) => d.title), <String>['1', '3']);
    expect(some.failed.single.name, '2.jpg');
    expect(c.read(importRunnerProvider), isNull);

    saver.failure = const AppFailure.storageFull();
    final ImportReport full = await runner.run(
      items,
      cancel: CancellationToken(),
    );
    expect(full.failed, hasLength(3));
    final ImportReport none = await runner.run(
      items,
      cancel: CancellationToken()..cancel(),
    );
    expect((none.isCancelled, none.saved.length), (true, 0));
    nothingLeft();
  });

  test('the type told by the other app counts when the name has none', () {
    final ImportBatchPlan plan = validateImportBatch(const <ImportCandidate>[
      ImportCandidate(id: 'a', name: 'scan', sizeMb: 1, mime: 'application/pdf'),
      ImportCandidate(id: 'b', name: 'pic.gif', sizeMb: 1, mime: 'image/gif'),
      ImportCandidate(id: 'c', name: 'x.docx', sizeMb: 1, mime: 'text/x'),
    ]);
    expect(plan.accepted.map((AcceptedImport a) => a.isImage), <bool>[
      false,
      true,
    ]);
    expect(plan.rejected.single.name, 'x.docx');
  });
}
