import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/presentation/sheets/add_document_sheet.dart';
import 'package:docscanner/features/import_export/domain/import_rules.dart';
import 'package:docscanner/features/import_export/presentation/screens/document_import_export_screen.dart';
import 'package:docscanner/features/local_backup/application/local_backup_providers.dart';
import 'package:docscanner/features/local_backup/data/mock_local_backups.dart';
import 'package:docscanner/features/local_backup/domain/local_backup_rules.dart';
import 'package:docscanner/features/local_backup/presentation/screens/local_backup_screen.dart';
import 'package:docscanner/features/pdf_tools/application/tool_job_controller.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/storage/presentation/screens/storage_screen.dart';
import 'package:docscanner/features/system_states/application/system_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

class _LowFreeMb extends StorageFreeMbNotifier {
  @override
  double build() => 20.0;
}

Widget _wrapScreen(Widget child, {List<dynamic> overrides = const []}) {
  return ProviderScope(
    overrides: [
      toolJobDurationProvider.overrideWithValue(const Duration(milliseconds: 5)),
      ...overrides.cast(),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Local backup pure domain rules', () {
    test('backupFileName formats deterministic timestamp', () {
      expect(
        backupFileName(DateTime(2026, 11, 4, 9, 5)),
        'DocScanner_2026-11-04_09-05.dsbak',
      );
      expect(
        backupFileName(DateTime(2026, 11, 4, 10, 42)),
        'DocScanner_2026-11-04_10-42.dsbak',
      );
    });

    test('validateKeepCount allows only 3, 5, 10', () {
      expect(validateKeepCount(3), isTrue);
      expect(validateKeepCount(5), isTrue);
      expect(validateKeepCount(10), isTrue);
      expect(validateKeepCount(0), isFalse);
      expect(validateKeepCount(4), isFalse);
      expect(validateKeepCount(7), isFalse);
    });

    test('backupsToPrune returns oldest beyond keepCount across 3, 5, 10', () {
      final List<LocalBackup> list = <LocalBackup>[
        for (int i = 0; i < 6; i++)
          LocalBackup(
            id: 'b$i',
            fileName: 'f$i.dsbak',
            createdLabel: 'today',
            sizeMb: 2.0,
            documentCount: 1,
          ),
      ];
      expect(backupsToPrune(list, 3).map((b) => b.id), ['b3', 'b4', 'b5']);
      expect(backupsToPrune(list, 5).map((b) => b.id), ['b5']);
      expect(backupsToPrune(list, 10), isEmpty);
    });

    test('canRestoreBackup enforces backup size plus 50 MB reserve', () {
      const LocalBackup backup = LocalBackup(
        id: 'b1',
        fileName: 'b.dsbak',
        createdLabel: 'Today',
        sizeMb: 18.4,
        documentCount: 12,
      );
      expect(canRestoreBackup(backup, 70.0), isTrue);
      expect(canRestoreBackup(backup, 68.4), isTrue);
      expect(canRestoreBackup(backup, 68.3), isFalse);
    });

    test('estimateBackupSizeMb scales total document size with floor', () {
      expect(estimateBackupSizeMb(0), 0.1);
      expect(estimateBackupSizeMb(20.0), 18.4);
    });
  });

  group('Import batch pure validation', () {
    test('rejects unsupported extension, oversized file, empty file, >100 cap', () {
      final ImportBatchPlan plan = validateImportBatch(<ImportCandidate>[
        const ImportCandidate(id: '1', name: 'Contract.PDF', sizeMb: 2.0),
        const ImportCandidate(id: '2', name: 'Photo.WEBP', sizeMb: 1.5),
        const ImportCandidate(id: '3', name: 'Bad.exe', sizeMb: 1.0),
        const ImportCandidate(id: '4', name: 'TooBig.pdf', sizeMb: 201.0),
        const ImportCandidate(id: '5', name: 'Zero.jpg', sizeMb: 0.0),
      ]);
      expect(plan.accepted.length, 2);
      expect(plan.rejected.length, 3);
      expect(plan.rejected[0].reason, 'Unsupported file type');
      expect(plan.rejected[1].reason, 'File is larger than 200 MB');
      expect(plan.rejected[2].reason, 'Empty file');
      expect(summaryText(plan), '2 files will be imported, 3 skipped');

      final List<ImportCandidate> overCap = <ImportCandidate>[
        for (int i = 0; i < 101; i++)
          ImportCandidate(id: 'f_$i', name: 'Doc_$i.pdf', sizeMb: 1.0),
      ];
      final ImportBatchPlan capPlan = validateImportBatch(overCap);
      expect(capPlan.accepted.length, 100);
      expect(capPlan.rejected.single.reason, 'Too many files (max 100)');
    });

    test('deduplicates repeated filenames inside same batch', () {
      final ImportBatchPlan plan = validateImportBatch(const <ImportCandidate>[
        ImportCandidate(id: '1', name: 'Report.pdf', sizeMb: 1.0),
        ImportCandidate(id: '2', name: 'report.jpg', sizeMb: 1.0),
        ImportCandidate(id: '3', name: 'Report.png', sizeMb: 1.0),
      ]);
      expect(
        plan.accepted.map((a) => a.finalTitle).toList(),
        <String>['Report', 'report (2)', 'Report (3)'],
      );
    });
  });

  group('LocalBackupScreen & DocumentImportExportScreen flows', () {
    testWidgets('Back up now adds backup and prunes beyond keepCount=3', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapScreen(const LocalBackupScreen()));
      await tester.pump();

      await tester.tap(find.text('5 backups'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 backups'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back up now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Backup created'), findsOneWidget);
      expect(find.textContaining('Removed 1 older backup'), findsOneWidget);

      await tester.tap(find.byIcon(Symbols.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Saved Backups (3)'), findsOneWidget);
    });

    testWidgets('Restore opens confirmation and blocks when storage is low', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          const LocalBackupScreen(),
          overrides: [storageFreeMbProvider.overrideWith(_LowFreeMb.new)],
        ),
      );
      await tester.pump();

      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Backup options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(find.text('Restore this backup?'), findsOneWidget);
      await tester.tap(find.text('Restore').last);
      await tester.pumpAndSettle();
      expect(find.text('Not enough storage space'), findsOneWidget);
    });

    testWidgets('Empty LocalBackupScreen shows empty state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          const LocalBackupScreen(),
          overrides: [
            localBackupRepositoryProvider.overrideWithValue(
              const EmptyLocalBackupRepository(),
            ),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('No local backups yet'), findsOneWidget);
    });

    testWidgets('Empty library disables ZIP export tile on ImportExportScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          const DocumentImportExportScreen(),
          overrides: [
            homeRepositoryProvider.overrideWith(EmptyHomeRepositoryNotifier.new),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('No documents to export'), findsOneWidget);
    });

    testWidgets('Import files adds accepted docs to libraryStoreProvider', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          toolJobDurationProvider.overrideWithValue(
            const Duration(milliseconds: 5),
          ),
        ],
      );
      addTearDown(container.dispose);
      final int initialDocs = container.read(libraryStoreProvider).documents.length;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DocumentImportExportScreen(),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Import PDFs and images'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contract_Signed.pdf').first);
      await tester.tap(find.text('Archive_Bundle.zip'));
      await tester.pump();
      await tester.tap(find.text('Import (2)'));
      await tester.pumpAndSettle();

      expect(find.text('1 file will be imported, 1 skipped'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('1 document imported'), findsOneWidget);
      expect(
        container.read(libraryStoreProvider).documents.length,
        initialDocs + 1,
      );
    });
  });

  group('Wired entry points', () {
    testWidgets('Settings navigates to Local Backup & Import/Export', (
      WidgetTester tester,
    ) async {
      final router = createRouter(initialLocation: '/settings');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.tap(find.text('Auto Local Backup and Restore'));
      await tester.pumpAndSettle();
      expect(find.byType(LocalBackupScreen), findsOneWidget);
    });

    testWidgets('Storage Local backups opens LocalBackupScreen', (
      WidgetTester tester,
    ) async {
      final router = createRouter(initialLocation: '/storage');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(StorageScreen), findsOneWidget);

      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Local backups').last);
      await tester.pumpAndSettle();
      expect(find.byType(LocalBackupScreen), findsOneWidget);
    });

    testWidgets('AddDocumentSheet opens ImportPickerSheet instead of stub', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => AddDocumentSheet.show(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Import Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Choose files to import'), findsOneWidget);
    });
  });
}
