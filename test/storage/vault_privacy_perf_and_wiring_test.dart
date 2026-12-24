import 'dart:io';
import 'dart:math';

import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/method_channel_free_space.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_maintenance.dart';
import 'package:docscanner/core/storage/vault_orphans.dart';
import 'package:docscanner/core/storage/vault_selftest.dart';
import 'package:docscanner/core/storage/vault_stats.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/widgets/cards/info_banner.dart';
import 'package:docscanner/core/widgets/dialogs/low_storage_dialog.dart';
import 'package:docscanner/features/backup/presentation/sheets/restore_sheet.dart';
import 'package:docscanner/features/export/presentation/sheets/export_sheet.dart';
import 'package:docscanner/features/pdf_tools/presentation/dialogs/simulated_job_dialog.dart';
import 'package:docscanner/features/pdf_tools/domain/tool_job.dart';
import 'package:docscanner/features/storage/application/storage_telemetry_provider.dart';
import 'package:docscanner/features/storage/presentation/screens/storage_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';
import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');

class _NullFreeSpace implements FreeSpaceSource {
  const _NullFreeSpace();

  @override
  Future<int?> freeBytes() async => null;
}

class _FixedFreeSpace implements FreeSpaceSource {
  const _FixedFreeSpace(this.bytes);
  final int bytes;

  @override
  Future<int?> freeBytes() async => bytes;
}

void main() {
  late TempDirScope scope;
  late AppDirectories dirs;

  setUp(() async {
    scope = await TempDirScope.create(prefix: 'vault_ppw_');
    dirs = AppDirectories.fromRoots(
      supportDir: scope.subDir('support', create: true),
      cacheDir: scope.subDir('cache', create: true),
    );
  });

  tearDown(() async {
    AppLogger.resetInstance();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.craftlineinteractive.docscanner/storage'),
          null,
        );
    await scope.dispose();
  });

  group('Privacy: Vault & maintenance never log paths, filenames, or doc IDs', () {
    test('FakeLogger contains zero temp paths, filenames, or hex IDs across all operations', () async {
      final FakeLogger logger = FakeLogger();
      AppLogger.instance = logger;

      const String secretDoc = 'deadbeefdeadbeefdeadbeefdeadbeef';
      const String secretPage = 'cafebabecafebabecafebabecafebabe';
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const UnknownFreeSpace(),
        idGenerator: IdGenerator(Random(9)),
      );
      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
      );

      final String pOrig = VaultLayout.pageOriginal(secretDoc, secretPage, 'jpg');
      await vault.writeBytes(pOrig, Uint8List.fromList(<int>[1, 2, 3]));
      await vault.readBytes(pOrig);
      try {
        final Stream<List<int>> failing = () async* {
          yield <int>[1];
          throw const FileSystemException(
            'Disk fail at C:\\secret\\path',
            'C:\\Users\\test\\vault\\docs\\deadbeef\\cafebabe.jpg',
          );
        }();
        await vault.writeStream(
          VaultLayout.pageOriginal(secretDoc, _hx(2), 'png'),
          failing,
        );
      } on AppException catch (_) {}

      try {
        await vault.copyMany(<(String, String)>[
          (pOrig, VaultLayout.pageOriginal(_hx(3), _hx(4), 'jpg')),
          (VaultLayout.pageOriginal(_hx(9), _hx(9), 'jpg'), VaultLayout.pageOriginal(_hx(3), _hx(5), 'jpg')),
        ]);
      } on AppException catch (_) {}

      await vault.deleteMany(<String>[pOrig, VaultLayout.pageThumb(secretDoc, secretPage)]);
      await maint.cleanStaleTemp();
      await maint.clearCache();
      await maint.sweepOrphans(mode: SweepMode.dryRun);
      await runVaultSelfTest(vault: vault, maintenance: maint, freeSpaceSource: const UnknownFreeSpace());

      const MethodChannel channel = MethodChannel(
        'com.craftlineinteractive.docscanner/storage',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            throw PlatformException(
              code: 'STORAGE_STAT_FAILED',
              message: dirs.supportDir.path,
            );
          });
      await const MethodChannelFreeSpaceSource(channel: channel).freeBytes();

      expect(logger.capturedEntries, isNotEmpty);
      for (final LogEntry entry in logger.capturedEntries) {
        final String text = '${entry.message} ${entry.fields}';
        expect(text.contains(scope.dir.path), isFalse, reason: text);
        expect(text.contains(secretDoc), isFalse, reason: text);
        expect(text.contains(secretPage), isFalse, reason: text);
        expect(text.contains(kVaultSelfTestDocId), isFalse, reason: text);
        expect(text.contains('.jpg'), isFalse, reason: text);
        expect(text.contains('.part'), isFalse, reason: text);
      }
    });
  });

  group('Performance benchmarks', () {
    test(
      '500 writes < 10s, 5000-file VaultStats < 3s, 20k computeOrphans < 1s',
      tags: const <String>['perf'],
      () async {
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const _FixedFreeSpace(500 * 1024 * 1024),
        idGenerator: IdGenerator(Random(1)),
      );
      final Uint8List payload = Uint8List.fromList(List<int>.filled(64, 7));

      final Stopwatch writeWatch = Stopwatch()..start();
      for (int i = 0; i < 500; i++) {
        await vault.writeBytes(
          VaultLayout.pageOriginal(_hx(1 + (i ~/ 20)), _hx(1000 + i), 'jpg'),
          payload,
        );
      }
      writeWatch.stop();

      // Create additional direct files up to 5000 total to benchmark VaultStats isolate scan.
      await dirs.ensureVaultInitialized();
      for (int i = 500; i < 5000; i++) {
        final String rel = VaultLayout.pageThumb(_hx(1 + (i ~/ 50)), _hx(1000 + i));
        final File f = dirs.resolveVaultFile(rel);
        f.parent.createSync(recursive: true);
        f.writeAsBytesSync(payload);
      }

      final Stopwatch statsWatch = Stopwatch()..start();
      final VaultStatsReport stats = await VaultStats.measure(dirs);
      statsWatch.stop();

      final List<DiskFile> manyDisk = <DiskFile>[
        for (int i = 0; i < 20000; i++)
          DiskFile(
            relPath: VaultLayout.pageOriginal(_hx(1 + (i ~/ 100)), _hx(1 + i), 'jpg'),
            sizeBytes: 100,
            modifiedAtMs: 1000,
          ),
      ];
      final Set<String> refs = <String>{
        for (int i = 0; i < 10000; i++)
          VaultLayout.pageOriginal(_hx(1 + (i ~/ 100)), _hx(1 + i), 'jpg'),
      };

      final Stopwatch orphanWatch = Stopwatch()..start();
      final List<DiskFile> orphans = computeOrphans(manyDisk, refs, 10000000);
      orphanWatch.stop();

      // ignore: avoid_print
      print(
        'VAULT_PERF: 500 writes=${writeWatch.elapsedMilliseconds} ms; '
        '5000-file stats=${statsWatch.elapsedMilliseconds} ms; '
        '20k orphans=${orphanWatch.elapsedMilliseconds} ms',
      );

      expect(stats.totalVaultFiles, 5000);
      expect(orphans.length, 10000);
      expect(writeWatch.elapsedMilliseconds, lessThan(10000));
      expect(statsWatch.elapsedMilliseconds, lessThan(3000));
      expect(orphanWatch.elapsedMilliseconds, lessThan(1000));
    });
  });

  group('Self-test & screen wiring', () {
    test('runVaultSelfTest passes cleanly and leaves self-test doc & tmp empty', () async {
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const _FixedFreeSpace(1024 * 1024 * 1024),
      );
      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
      );

      final VaultSelfTestReport report = await runVaultSelfTest(
        vault: vault,
        maintenance: maint,
        freeSpaceSource: const _FixedFreeSpace(1024 * 1024 * 1024),
      );
      expect(report.passed, isTrue, reason: 'Failed step: ${report.failedStep}');
      expect(report.freeSpaceKnown, isTrue);
      expect(
        await dirs.resolveVaultDir(VaultLayout.documentDir(kVaultSelfTestDocId)).exists(),
        isFalse,
      );
      expect(await vault.listAreaFiles(kVaultTmpDir), isEmpty);
    });

    testWidgets('StorageScreen refreshes on open, hides low-space banner on null, keeps demo values', (
      WidgetTester tester,
    ) async {
      await tester.runAsync(() async {
        await scope.file('cache/test.dat', createParents: true).writeAsBytes(
          Uint8List(3 * 1024 * 1024),
        );
      });

      // Production with null free space -> Device free space unavailable, no warning banner.
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey<String>('prod_storage_scope'),
          child: emptyTestScope(
            overrides: [
              appDirectoriesProvider.overrideWith((Ref ref) async => dirs),
              freeSpaceSourceProvider.overrideWithValue(const _NullFreeSpace()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const StorageScreen(),
            ),
          ),
        ),
      );
      await tester.pump(); // fires postFrameCallback -> refresh()
      final ProviderContainer prodContainer = ProviderScope.containerOf(
        tester.element(find.byType(StorageScreen)),
      );
      for (int i = 0;
          i < 50 && prodContainer.read(storageTelemetryProvider).measuredAt == null;
          i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        });
        await tester.pump();
      }
      await tester.pump();
      expect(prodContainer.read(storageTelemetryProvider).measuredAt, isNotNull);
      expect(
        prodContainer.read(storageTelemetryProvider).cacheBytes,
        3 * 1024 * 1024,
      );
      expect(find.text('Device free space unavailable'), findsOneWidget);
      expect(find.byType(InfoBanner), findsNothing);
      expect(find.textContaining('3 MB'), findsAtLeastNWidgets(1));
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pump();
      expect(find.text('3 MB'), findsOneWidget);

      // Demo mode preserves fixed 142 MB cache and 11.7 GB free.
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey<String>('demo_storage_scope'),
          child: demoTestScope(
            child: MaterialApp(
              key: const ValueKey<String>('demo_storage'),
              theme: AppTheme.light,
              home: const StorageScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('11.7 GB free on this device'), findsOneWidget);
      expect(find.textContaining('142 MB'), findsAtLeastNWidgets(1));
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pump();
      expect(find.text('142 MB'), findsOneWidget);
    });

    testWidgets('null free space never triggers LowStorageDialog in Export, Restore, or PDF tool jobs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        emptyTestScope(
          overrides: [
            freeSpaceSourceProvider.overrideWithValue(const _NullFreeSpace()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (BuildContext context, WidgetRef ref, _) {
                  // Ensure telemetry exists cleanly with freeBytes == null.
                  ref.watch(storageTelemetryProvider);
                  return Column(
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: () =>
                            ExportSheet.openForDocument(context, ref),
                        child: const Text('Export'),
                      ),
                      ElevatedButton(
                        onPressed: () => RestoreSheet.show(context),
                        child: const Text('RestoreSheet'),
                      ),
                      ElevatedButton(
                        onPressed: () => SimulatedJobDialog.run(
                          context,
                          ref,
                          label: 'Working',
                          result: const ToolResult(
                            title: 'Done',
                            fileNames: <String>['doc.pdf'],
                            sizeLabel: '1 MB',
                            pageCount: 50,
                          ),
                          pageCount: 50,
                        ),
                        child: const Text('ToolJob'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Export'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LowStorageDialog), findsNothing);
      expect(find.byType(ExportSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(ExportSheet))).pop();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('RestoreSheet'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LowStorageDialog), findsNothing);
      expect(find.byType(RestoreSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(RestoreSheet))).pop();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('ToolJob'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LowStorageDialog), findsNothing);
      expect(find.byType(SimulatedJobDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
