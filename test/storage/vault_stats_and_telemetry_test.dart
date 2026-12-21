import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/method_channel_free_space.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_maintenance.dart';
import 'package:docscanner/core/storage/vault_stats.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/storage/application/storage_providers.dart';
import 'package:docscanner/features/storage/application/storage_telemetry_provider.dart';
import 'package:docscanner/features/storage/domain/storage_usage.dart';
import 'package:docscanner/features/system_states/application/system_state_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';
import '../support/temp_dir_scope.dart';

int _tickCounter = 0;

/// Top-level sendable clock advancing 2 seconds per read inside `Isolate.run`
/// to verify the time-budget partial flag without real sleeps.
int _fastAdvancingClockMs() {
  _tickCounter += 2000;
  return 1700000000000 + _tickCounter;
}

class _FixedFreeSpaceSource implements FreeSpaceSource {
  const _FixedFreeSpaceSource(this.bytes);
  final int? bytes;

  @override
  Future<int?> freeBytes() async => bytes;
}

class _FailingClearMaintenance extends VaultMaintenance {
  _FailingClearMaintenance({
    required super.directories,
    required super.vault,
  });

  @override
  Future<CacheClearReport> clearCache() async {
    return const CacheClearReport(
      deletedBytes: 0,
      deletedFiles: 0,
      failedFiles: 1,
      succeeded: false,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TempDirScope scope;
  late AppDirectories dirs;

  const String docId = '00000000000000000000000000000011';
  const String pageId = '00000000000000000000000000000022';

  setUp(() async {
    scope = await TempDirScope.create(prefix: 'vault_stats_');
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

  group('MethodChannelFreeSpaceSource', () {
    test('returns bytes from platform channel and maps missing/platform errors to null', () async {
      const MethodChannel channel = MethodChannel(
        'com.craftlineinteractive.docscanner/storage',
      );
      const MethodChannelFreeSpaceSource src = MethodChannelFreeSpaceSource(
        channel: channel,
      );

      // No handler installed -> MissingPluginException -> null.
      expect(await src.freeBytes(), isNull);

      // Valid integer reply.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            expect(call.method, 'getFreeBytes');
            return 2048 * 1024 * 1024;
          });
      expect(await src.freeBytes(), 2048 * 1024 * 1024);

      // PlatformException -> null (never crashes).
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            throw PlatformException(code: 'STORAGE_STAT_FAILED');
          });
      expect(await src.freeBytes(), isNull);
    });
  });

  group('VaultStats isolate scan', () {
    test('measures areas and cache off main isolate, skipping symlinks & enforcing budget', () async {
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const UnknownFreeSpace(),
        idGenerator: IdGenerator(Random(3)),
      );
      await vault.writeBytes(
        VaultLayout.pageOriginal(docId, pageId, 'jpg'),
        Uint8List(1200),
      );
      await vault.writeBytes(
        VaultLayout.pageThumb(docId, pageId),
        Uint8List(300),
      );
      await vault.writeBytes(
        VaultLayout.exportPath('report.pdf'),
        Uint8List(500),
      );
      final File cacheFile = scope.file('cache/render.bin', createParents: true);
      await cacheFile.writeAsBytes(Uint8List(4096));

      final VaultStatsReport full = await VaultStats.measure(dirs);
      expect(full.isPartial, isFalse);
      expect(full.areas[kVaultDocsDir]?.bytes, 1200);
      expect(full.areas[kVaultDocsDir]?.fileCount, 1);
      expect(full.areas[kVaultThumbsDir]?.bytes, 300);
      expect(full.areas[kVaultThumbsDir]?.fileCount, 1);
      expect(full.areas[kVaultExportsDir]?.bytes, 500);
      expect(full.cacheBytes, 4096);
      expect(full.cacheFileCount, 1);
      expect(full.workerIsolateName, isNot(equals(Isolate.current.debugName)));

      // Symlink skipping check inside VaultStats.
      final File externalSecret = scope.file('outside.bin', createParents: true);
      await externalSecret.writeAsBytes(Uint8List(99999));
      final File sym = dirs.resolveVaultFile(
        VaultLayout.backupPath('link_test.dsbak'),
      );
      await sym.parent.create(recursive: true);
      try {
        await Link(sym.path).create(externalSecret.path);
        final VaultStatsReport withLink = await VaultStats.measure(dirs);
        expect(withLink.areas[kVaultBackupsDir]?.bytes, 0);
      } on FileSystemException {
        // Windows privilege restriction for symlink creation: skip only symlink subcheck.
      }

      // Deterministic budget timeout sets partial flag cleanly.
      final VaultStatsReport partialReport = await VaultStats.measure(
        dirs,
        timeBudget: const Duration(milliseconds: 1500),
        sendableClockMs: _fastAdvancingClockMs,
      );
      expect(partialReport.isPartial, isTrue);
    });
  });

  group('Storage telemetry & failure preservation', () {
    test('production telemetry updates effectiveFreeMbProvider & cacheMb; clear failure preserves cache', () async {
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const UnknownFreeSpace(),
      );
      await vault.writeBytes(
        VaultLayout.pageOriginal(docId, pageId, 'jpg'),
        Uint8List(2048),
      );
      await scope.file('cache/c1.dat', createParents: true).writeAsBytes(
        Uint8List(2 * 1024 * 1024),
      );

      final ProviderContainer container = createEmptyContainer(
        overrides: [
          appDirectoriesProvider.overrideWith((Ref ref) async => dirs),
          freeSpaceSourceProvider.overrideWithValue(
            const _FixedFreeSpaceSource(400 * 1024 * 1024),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Before refresh: unknown free space -> null effectiveFreeMb -> isLowSpace false.
      expect(container.read(effectiveFreeMbProvider), isNull);
      expect(isLowSpace(container.read(effectiveFreeMbProvider)), isFalse);

      await container.read(storageTelemetryProvider.notifier).refresh();
      expect(container.read(effectiveFreeMbProvider), closeTo(400.0, 0.01));
      expect(isLowSpace(container.read(effectiveFreeMbProvider)), isTrue);
      expect(container.read(storageUsageProvider).cacheMb, closeTo(2.0, 0.01));
      expect(container.read(storageTelemetryProvider).vaultBytes, 2048);

      // Clear cache succeeds and drops cacheMb to 0 + empties disk contents.
      final bool cleared =
          await container.read(storageControllerProvider.notifier).clearCache();
      expect(cleared, isTrue);
      expect(container.read(storageUsageProvider).cacheMb, 0.0);
      expect(await dirs.cacheDir.list().isEmpty, isTrue);

      // Failing clearCache keeps existing telemetry cacheBytes intact.
      await scope.file('cache/c2.dat', createParents: true).writeAsBytes(
        Uint8List(1024 * 1024),
      );
      final ProviderContainer failContainer = createEmptyContainer(
        overrides: [
          appDirectoriesProvider.overrideWith((Ref ref) async => dirs),
          vaultMaintenanceProvider.overrideWith(
            (Ref ref) async => _FailingClearMaintenance(
              directories: dirs,
              vault: vault,
            ),
          ),
        ],
      );
      addTearDown(failContainer.dispose);
      await failContainer.read(storageTelemetryProvider.notifier).refresh();
      final double beforeFailMb = failContainer.read(storageUsageProvider).cacheMb;
      expect(beforeFailMb, closeTo(1.0, 0.01));

      final bool failResult =
          await failContainer.read(storageControllerProvider.notifier).clearCache();
      expect(failResult, isFalse);
      expect(failContainer.read(storageUsageProvider).cacheMb, beforeFailMb);
    });
  });
}
