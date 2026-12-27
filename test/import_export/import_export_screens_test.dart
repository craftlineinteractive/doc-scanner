import 'dart:typed_data';

import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/platform/device_files.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/features/export/application/export_controller.dart';
import 'package:docscanner/features/export/domain/document_exporter.dart';
import 'package:docscanner/features/export/presentation/screens/export_success_screen.dart';
import 'package:docscanner/features/export/presentation/sheets/export_sheet.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/import_export/application/import_providers.dart';
import 'package:docscanner/features/import_export/domain/document_importer.dart';
import 'package:docscanner/features/import_export/domain/import_rules.dart';
import 'package:docscanner/features/import_export/presentation/flows/import_flows.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:docscanner/features/system_states/application/device_files_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_device_files.dart';

class _Exporter implements DocumentExporter {
  ExportRequest? asked;
  String? refusal;
  @override
  Future<ExportedFiles> make(
    ExportRequest request, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    asked = request;
    if (refusal != null) throw ExportNotPossible(refusal!);
    return const ExportedFiles(
      paths: <String>['/share/Bill.pdf'],
      mime: 'application/pdf',
      bytes: 2097152,
      pageCount: 3,
    );
  }

  @override
  Future<ExportedFiles> picture(Uint8List png, String name) =>
      throw UnimplementedError();
  @override
  Future<void> clearOld({Duration? olderThan}) async {}
}

class _Importer implements DocumentImporter {
  @override
  Future<ScanDocument> import(
    AcceptedImport item,
    ImportSettings settings, {
    void Function(int done, int all)? onProgress,
    CancellationToken? cancel,
  }) async {
    if (item.finalTitle == 'Locked') {
      throw const ImportNotPossible('Protected with a password');
    }
    return ScanDocument(
      id: item.finalTitle,
      title: item.finalTitle,
      pageCount: 2,
      sizeMb: 1,
      modifiedAt: DateTime(2026),
    );
  }

  @override
  Future<ScanPage> photo(
    PickedFile file,
    String id,
    String path,
    ImportSettings settings,
  ) => throw UnimplementedError();
}

void main() {
  late FakeDeviceFiles device;
  late _Exporter exporter;

  setUp(() {
    device = FakeDeviceFiles();
    exporter = _Exporter();
  });

  Future<void> show(
    WidgetTester tester,
    void Function(BuildContext context, WidgetRef ref) onTap,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Consumer(
              builder: (BuildContext context, WidgetRef ref, _) => TextButton(
                onPressed: () => onTap(context, ref),
                child: const Text('Start'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.exportSuccess,
          builder: (_, _) => const ExportSuccessScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productionDeviceFilesProvider.overrideWithValue(device),
          productionDocumentExporterProvider.overrideWithValue(exporter),
          productionDocumentImporterProvider.overrideWithValue(_Importer()),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
  }

  testWidgets('export makes the chosen document, saves and shares it', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      (BuildContext context, WidgetRef ref) => ExportSheet.openForDocument(
        context,
        ref,
        ids: <String>['doc'],
        title: 'Bill',
        pageCount: 3,
      ),
    );
    await tester.tap(find.text('Save to device'));
    await tester.pumpAndSettle();
    expect(exporter.asked!.documentIds, <String>['doc']);
    expect(device.given.single.$1, 'downloads');
    expect(find.textContaining('Bill.pdf'), findsWidgets);
    await tester.tap(find.text('Share').last);
    await tester.pumpAndSettle();
    expect(device.given.last.$1, 'share');
    expect(device.given.last.$2, <String>['/share/Bill.pdf']);
  });

  testWidgets('an export that is not possible says why', (
    WidgetTester tester,
  ) async {
    exporter.refusal = 'Page 2 is missing';
    await show(
      tester,
      (BuildContext context, WidgetRef ref) => ExportSheet.openForDocument(
        context,
        ref,
        ids: <String>['doc'],
        title: 'Bill',
        pageCount: 3,
      ),
    );
    await tester.tap(find.text('Save to device'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 is missing'), findsOneWidget);
    expect(device.given, isEmpty);
  });

  testWidgets('import shows what was left out and why, then the result', (
    WidgetTester tester,
  ) async {
    device.picked = const <PickedFile>[
      PickedFile(uri: 'a', name: 'Bill.jpg', bytes: 9, mime: 'image/jpeg'),
      PickedFile(uri: 'b', name: 'Locked.pdf', bytes: 9, mime: null),
      PickedFile(uri: 'c', name: 'notes.docx', bytes: 9, mime: null),
    ];
    await show(
      tester,
      (BuildContext context, WidgetRef ref) => runImportFilesFlow(context),
    );
    expect(find.textContaining('notes.docx'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Protected with a password'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('1 document imported'), findsOneWidget);
    expect(find.textContaining('Bill'), findsWidgets);
  });
}
