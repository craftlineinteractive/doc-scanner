import 'dart:io';

import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/storage/page_file_probe.dart';
import 'package:docscanner/core/widgets/navigation/folder_path_bar.dart';
import 'package:docscanner/features/folders/presentation/screens/folder_detail_screen.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/library/application/document_files_provider.dart';
import 'package:docscanner/features/library/domain/document_details.dart';
import 'package:docscanner/features/library/presentation/sheets/document_details_sheet.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/storage/application/storage_providers.dart';
import 'package:docscanner/features/storage/application/storage_telemetry_provider.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_maintenance.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/temp_dir_scope.dart';
import '../support/test_container.dart';

class _Free implements FreeSpaceSource {
  @override
  Future<int?> freeBytes() async => 1 << 30;
}

Future<void> _pump(WidgetTester tester, ProviderContainer c, Widget child) {
  tester.view.physicalSize = const Size(1080, 3600);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  addTearDown(c.dispose);
  return tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/start',
          routes: <RouteBase>[
            GoRoute(path: '/start', builder: (_, _) => child),
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const Text('HOME'),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a new date choice shows at once on an open Home', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = createContainer(withDemo: true);
    await _pump(tester, c, const HomeScreen());
    await tester.pumpAndSettle();
    expect(find.textContaining('30 Jul 2026'), findsWidgets);
    expect(find.textContaining('· 12 Oct'), findsWidgets);
    c
        .read(settingsProvider.notifier)
        .setDateTimeFormat(SettingsDateTimeFormat.format4);
    await tester.pumpAndSettle();
    expect(find.textContaining('30 Jul 2026'), findsNothing);
    expect(find.textContaining('Jul 30, 2026'), findsWidgets);
    expect(find.textContaining('· Oct 12'), findsWidgets);
  });

  testWidgets('the folder path follows its setting and opens Home', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = createContainer(withDemo: true);
    await _pump(tester, c, const FolderDetailScreen(folderId: 'folder_client_files'));
    await tester.pumpAndSettle();
    expect(find.byType(FolderPathBar), findsOneWidget);
    c.read(settingsProvider.notifier).setFolderNavigationPath(false);
    await tester.pumpAndSettle();
    expect(find.byType(FolderPathBar), findsNothing);
    c.read(settingsProvider.notifier).setFolderNavigationPath(true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('an unknown folder is not replaced by another one', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      createContainer(withDemo: true),
      const FolderDetailScreen(folderId: 'gone'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Folder not found'), findsOneWidget);
  });

  testWidgets('long and deep paths fit and every step opens its folder', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final List<String> opened = <String>[];
    Widget bar(int count) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
          body: FolderPathBar(
            steps: <FolderPathStep>[
              for (int i = 0; i < count; i++)
                FolderPathStep(
                  label: 'Folder $i with a very long name',
                  onTap: i == count - 1 ? null : () => opened.add('$i'),
                ),
            ],
          ),
        ),
      ),
    );
    for (final int count in <int>[1, 2, 4, 8]) {
      await tester.pumpWidget(bar(count));
      expect(tester.takeException(), isNull, reason: '$count steps');
      expect(find.textContaining('Folder ${count - 1} '), findsOneWidget);
    }
    // Eight steps: first, menu with 1 to 5, then 6 and the open folder 7.
    await tester.tap(find.textContaining('Folder 0 '));
    await tester.tap(find.textContaining('Folder 6 '));
    for (final int hidden in <int>[1, 5]) {
      await tester.tap(find.text('…'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Folder $hidden '));
      await tester.pumpAndSettle();
    }
    expect(opened, <String>['0', '6', '1', '5']);
  });

  group('details', () {
    final ScanDocument stored = ScanDocument(
      id: 'stored',
      title: 'Lease',
      pageCount: 3,
      sizeBytesExact: 2048,
      createdAt: DateTime(2026, 10, 9, 14, 5),
      modifiedAt: DateTime(2026, 11, 3, 0, 0),
      isFavorite: true,
      isLocked: true,
    );

    Future<void> open(WidgetTester tester, PageFilesReport? report) async {
      final ProviderContainer c = createContainer(
        withDemo: true,
        overrides: [
          documentFilesReaderProvider.overrideWithValue((_) async => report),
        ],
      );
      await _pump(
        tester,
        c,
        Scaffold(body: LibraryDocumentDetailsSheet(document: stored)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('show measured files and never sample values', (
      WidgetTester tester,
    ) async {
      final List<String> copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
          }
          return null;
        },
      );
      await open(
        tester,
        const PageFilesReport(
          pageCount: 3,
          totalBytes: 3 * 1024 * 1024,
          unreadablePages: 0,
          sizes: <(int, int)>[(3000, 4000), (800, 600)],
        ),
      );
      for (final String shown in <String>[
        '3 pages', '3.0 MB', '3000 × 4000 px and 1 more', //
        '9 Oct 2026, 2:05 PM', 'Yesterday, 12:00 AM', 'Never', 'Locked', 'Yes',
      ]) {
        expect(find.text(shown), findsOneWidget, reason: shown);
      }
      for (final String madeUp in <String>[
        'DPI', 'Colour', 'Text recognition', 'PDF document', //
      ]) {
        expect(find.textContaining(madeUp), findsNothing, reason: madeUp);
      }
      expect(find.textContaining('cannot be read'), findsNothing);
      await tester.tap(find.byTooltip('Copy path'));
      await tester.pump();
      expect(copied, <String>['Doc Scanner']);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('say when page files are missing or damaged', (
      WidgetTester tester,
    ) async {
      await open(
        tester,
        const PageFilesReport(
          pageCount: 2,
          totalBytes: 10,
          unreadablePages: 1,
          sizes: <(int, int)>[(800, 600)],
        ),
      );
      expect(find.text('Some page files cannot be read'), findsOneWidget);
      // One damaged file, one page without a record.
      expect(
        find.text('2 of 3 pages are missing or damaged.'),
        findsOneWidget,
      );
      expect(find.text('2 KB'), findsOneWidget, reason: 'saved size');
    });
  });

  test('a small stored file is never shown as 0.0 MB', () {
    expect(documentSizeText(9000 / 1048576, measured: true), '9 KB');
    expect(documentSizeText(2.5, measured: true), '2.5 MB');
    expect(documentSizeText(0.8, measured: false), '0.8 MB');
  });

  test('storage shows measured sizes and clearing removes only cache', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'storage_');
    addTearDown(temp.dispose);
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final Vault vault = Vault(directories: dirs, freeSpaceSource: _Free());
    final String docId = 'a' * 32;
    final String pageId = 'b' * 32;
    const int mb = 1024 * 1024;
    await vault.writeBytes(
      VaultLayout.pageOriginal(docId, pageId),
      Uint8List(mb),
    );
    await vault.writeBytes(VaultLayout.pageThumb(docId, pageId), Uint8List(mb));
    final File cached = File('${dirs.cacheDir.path}/x/y.bin')
      ..createSync(recursive: true)
      ..writeAsBytesSync(Uint8List(2 * mb));

    final ProviderContainer c = createContainer(
      overrides: [
        appDirectoriesProvider.overrideWith((_) async => dirs),
        libraryActiveBytesProvider.overrideWith((_) => Stream<int>.value(mb)),
        freeSpaceSourceProvider.overrideWithValue(_Free()),
        vaultMaintenanceProvider.overrideWith(
          (_) async => VaultMaintenance(directories: dirs, vault: vault),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(storageUsageProvider, (_, _) {});
    await c.read(storageTelemetryProvider.notifier).refresh();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(storageUsageProvider).cacheMb, 2);
    expect(
      c.read(storageUsageProvider).documentsMb,
      2,
      reason: 'saved pages and previews',
    );
    expect(c.read(storageUsageProvider).ocrLanguagesMb, 0);
    expect(c.read(storageUsageProvider).localBackupsMb, 0);

    expect(await c.read(storageControllerProvider.notifier).clearCache(), isTrue);
    expect(c.read(storageUsageProvider).cacheMb, 0);
    expect(cached.existsSync(), isFalse);
    expect(await vault.exists(VaultLayout.pageOriginal(docId, pageId)), isTrue);
    expect(await vault.exists(VaultLayout.pageThumb(docId, pageId)), isTrue);
  });

  test('a refresh during a measurement measures again', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'again_');
    addTearDown(temp.dispose);
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    int reads = 0;
    late ProviderContainer c;
    c = createContainer(
      overrides: [
        appDirectoriesProvider.overrideWith((_) async => dirs),
        freeSpaceSourceProvider.overrideWithValue(
          _CountingFree(() {
            reads++;
            if (reads == 1) {
              File('${dirs.cacheDir.path}/late.bin').writeAsBytesSync(
                Uint8List(1024),
              );
              c.read(storageTelemetryProvider.notifier).refresh();
            }
          }),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(storageTelemetryProvider.notifier).refresh();
    expect(reads, 2);
    expect(c.read(storageTelemetryProvider).cacheBytes, 1024);
    expect(c.read(storageTelemetryProvider).isRefreshing, isFalse);
  });
}

class _CountingFree implements FreeSpaceSource {
  _CountingFree(this.onRead);
  final void Function() onRead;
  @override
  Future<int?> freeBytes() async {
    await Future<void>.value();
    onRead();
    return 1;
  }
}
