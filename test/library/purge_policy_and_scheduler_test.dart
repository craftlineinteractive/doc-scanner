import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/clock_provider.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:docscanner/features/trash/application/trash_purge_scheduler.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/purge_policy.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:docscanner/features/trash/domain/trash_repository.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import '../support/test_container.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFree implements FreeSpaceSource {
  const _UnlimitedFree();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

class _CountingFakeTrashRepo implements PersistentTrashRepository {
  int maxKnown = 0;
  int expired = 0;
  int purgeBatchCalls = 0;
  final Completer<void> firstGate = Completer<void>();

  @override
  bool get isPersistent => true;
  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];
  @override
  Stream<List<TrashItem>> watchTrashedItems() => Stream<List<TrashItem>>.value(const <TrashItem>[]);
  @override
  Future<int> maxKnownTimestampMs() async => maxKnown;
  @override
  Future<int> countExpired(int nowMs, {int retentionDays = 30}) async => expired;
  @override
  Future<TrashPurgeResult> purgeExpiredBatch({required int nowMs, int retentionDays = 30, int batchSize = 100}) async {
    purgeBatchCalls++;
    final int del = expired > batchSize ? batchSize : expired;
    expired -= del;
    return TrashPurgeResult(deletedDocuments: del, remainingExpired: expired);
  }
  @override
  Future<TrashDeleteResult> hardDeleteItems(List<TrashItem> items) async => const TrashDeleteResult.ok();
  @override
  Future<TrashDeleteResult> emptyTrash() async => const TrashDeleteResult.ok();
  @override
  Future<dynamic> noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<void> dispose() async {}
}

void main() {
  late FakeLogger fakeLogger;
  late AppLogger prevLogger;

  setUp(() {
    prevLogger = AppLogger.instance;
    fakeLogger = FakeLogger();
    AppLogger.instance = fakeLogger;
  });

  tearDown(() {
    AppLogger.instance = prevLogger;
  });

  test('TrashPurgePolicy enforces exact 30d boundary, future immunity, clock behind & 6h/60s windows', () {
    const int d30 = 30 * Duration.millisecondsPerDay;
    const int nowMs = 100 * Duration.millisecondsPerDay;
    expect(TrashPurgePolicy.isExpired(deletedAtMs: nowMs - d30 + 1, nowMs: nowMs), isFalse);
    expect(TrashPurgePolicy.isExpired(deletedAtMs: nowMs - d30, nowMs: nowMs), isTrue);
    expect(TrashPurgePolicy.isExpired(deletedAtMs: nowMs + 1000, nowMs: nowMs), isFalse);
    expect(TrashPurgePolicy.isClockBehind(nowMs: nowMs - 1, maxKnownTimestampMs: nowMs), isTrue);
    expect(TrashPurgePolicy.shouldSkipResume(nowMs: 1000 + 6 * 3600 * 1000 - 1, lastResumeMs: 1000), isTrue);
    expect(TrashPurgePolicy.shouldSkipResume(nowMs: 1000 + 6 * 3600 * 1000, lastResumeMs: 1000), isFalse);
    expect(TrashPurgePolicy.shouldSkipTrigger(isRunning: false, nowMs: 1000 + 59999, lastStartedMs: 1000), isTrue);
    expect(TrashPurgePolicy.shouldSkipTrigger(isRunning: false, nowMs: 1000 + 60000, lastStartedMs: 1000), isFalse);
  });

  test('TrashPurgeScheduler blocks on backward clock with one warning, respects 100 cap & 6h resume cooldown', () async {
    final _CountingFakeTrashRepo repo = _CountingFakeTrashRepo()
      ..maxKnown = 200000
      ..expired = 150;
    DateTime now = DateTime.fromMillisecondsSinceEpoch(100000);
    final TrashPurgeScheduler scheduler = TrashPurgeScheduler(
      repository: repo,
      clock: () => now,
      logger: fakeLogger,
    );

    // Clock behind -> skips with one warning & 0 batch deletes.
    final TrashPurgeResult blocked = await scheduler.runNow();
    expect(blocked.skippedDueToClock, isTrue);
    expect(repo.purgeBatchCalls, 0);
    expect(fakeLogger.capturedEntries.where((e) => e.message.contains('clock behind')).length, 1);

    // Advance clock past maxKnown & dedup -> runs 4 chunks of 25 (capped at 100), leaving 50!
    now = DateTime.fromMillisecondsSinceEpoch(300000);
    final TrashPurgeResult capped = await scheduler.runOnResume();
    expect(capped.deletedDocuments, 100);
    expect(capped.remainingExpired, 50);
    expect(repo.purgeBatchCalls, 4);

    // Subsequent resume 1h later is skipped by 6h cooldown; 6h later resumes cleanly.
    now = now.add(const Duration(hours: 1));
    expect((await scheduler.runOnResume()).deletedDocuments, 0);
    now = now.add(const Duration(hours: 5));
    final TrashPurgeResult nextRun = await scheduler.runOnResume();
    expect(nextRun.deletedDocuments, 50);
    expect(nextRun.remainingExpired, 0);
  });

  testWidgets('Opening TrashScreen repeatedly within 60s starts at most ONE purge', (WidgetTester tester) async {
    final _CountingFakeTrashRepo repo = _CountingFakeTrashRepo()
      ..maxKnown = 1000
      ..expired = 2;
    final DateTime fixed = DateTime.fromMillisecondsSinceEpoch(5000);
    final TrashPurgeScheduler scheduler = TrashPurgeScheduler(repository: repo, clock: () => fixed);

    final ProviderContainer container = createContainer(
      overrides: <Override>[
        productionTrashRepositoryProvider.overrideWithValue(repo),
        trashPurgeSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TrashScreen()),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TrashScreen()),
      ),
    );
    await tester.pump();
    expect(scheduler.completedOrStartedRuns, 1);
  });

  test('DatabaseTrashRepository deletes vault files on purge while future-dated doc stays safe', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'purge_real_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(7));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    DateTime clockNow = DateTime(2026, 1, 1);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => clockNow, idGenerator: ids);
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(
      db: db,
      vault: vault,
      clock: () => clockNow,
    );
    addTearDown(() async {
      await trashRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String oldDoc = ids.nextId();
    final String futureDoc = ids.nextId();
    final String oldRel = VaultLayout.pageOriginal(oldDoc, ids.nextId());
    final String futRel = VaultLayout.pageOriginal(futureDoc, ids.nextId());
    await vault.writeBytes(oldRel, Uint8List(64));
    await vault.writeBytes(futRel, Uint8List(64));

    await db.documentsDao.createWithPages(
      id: oldDoc,
      title: 'Old',
      pages: <NewPageInput>[NewPageInput(originalRelPath: oldRel, widthPx: 10, heightPx: 10, sizeBytes: 64)],
      nowMs: clockNow.millisecondsSinceEpoch,
    );
    await db.trashDao.softDeleteDocuments(<String>[oldDoc], nowMs: clockNow.millisecondsSinceEpoch);

    // Future deleted doc relative to purge time
    final DateTime purgeTime = clockNow.add(const Duration(days: 31));
    await db.documentsDao.createWithPages(
      id: futureDoc,
      title: 'Future',
      pages: <NewPageInput>[NewPageInput(originalRelPath: futRel, widthPx: 10, heightPx: 10, sizeBytes: 64)],
      nowMs: purgeTime.millisecondsSinceEpoch,
    );
    await db.trashDao.softDeleteDocuments(
      <String>[futureDoc],
      nowMs: purgeTime.add(const Duration(days: 1)).millisecondsSinceEpoch,
    );

    clockNow = purgeTime;
    final TrashPurgeResult res = await trashRepo.purgeExpiredBatch(nowMs: purgeTime.millisecondsSinceEpoch);
    expect(res.deletedDocuments, 1);
    expect(res.deletedFiles, 1);
    expect(await vault.exists(oldRel), isFalse);
    expect(await vault.exists(futRel), isTrue);
  });

  testWidgets('DocScannerApp disposes lifecycle listener without leaks', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          disableStartupMaintenanceProvider.overrideWithValue(true),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 1)),
        ],
        child: const DocScannerApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
