import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/dev/library/library_selftest.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFree implements FreeSpaceSource {
  const _UnlimitedFree();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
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

  test('SerialWriteQueue unblocks next task after throw and timeout and logs op kind only', () async {
    final SerialWriteQueue queue = SerialWriteQueue(
      timeout: const Duration(milliseconds: 50),
      logger: fakeLogger,
    );

    final List<String> order = <String>[];
    final Future<void> failing = queue.run<void>('test.throw', () async {
      order.add('throw');
      throw const AppException(AppFailure.validation('bad'));
    });
    final Future<void> hanging = queue.run<void>('test.hang', () async {
      order.add('hang');
      await Completer<void>().future;
    });
    final Future<String> trailing = queue.run<String>('test.ok', () async {
      order.add('ok');
      return 'done';
    });

    await expectLater(failing, throwsA(isA<AppException>()));
    await expectLater(hanging, throwsA(isA<TimeoutException>()));
    expect(await trailing, 'done');
    expect(order, <String>['throw', 'hang', 'ok']);

    final List<String> messages = fakeLogger.capturedEntries.map((e) => '${e.message} ${e.fields}').toList();
    expect(messages.any((m) => m.contains('op: test.throw')), isTrue);
    expect(messages.any((m) => m.contains('op: test.hang')), isTrue);
  });

  test('concurrent purge, restore, and merge sharing SerialWriteQueue stay consistent & pass all 13 invariants', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'queue_mix_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(33));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    DateTime clockNow = DateTime(2026, 2, 1);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => clockNow, idGenerator: ids);
    final SerialWriteQueue sharedQueue = SerialWriteQueue();
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      writeQueue: sharedQueue,
      clock: () => clockNow,
      idGenerator: ids,
    );
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(
      db: db,
      vault: vault,
      writeQueue: sharedQueue,
      clock: () => clockNow,
    );
    addTearDown(() async {
      await trashRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    Future<String> makeDoc(String title) async {
      final String id = ids.nextId();
      final String rel = VaultLayout.pageOriginal(id, ids.nextId());
      await vault.writeBytes(rel, Uint8List(48));
      await libRepo.createDocumentFromPageFiles(
        id: id,
        title: title,
        pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
      );
      return id;
    }

    final String dExp = await makeDoc('ExpiredDoc');
    final String dRestore = await makeDoc('RestoreDoc');
    final String dMergeA = await makeDoc('MergeA');
    final String dMergeB = await makeDoc('MergeB');
    await libRepo.softDeleteDocuments(<String>{dExp});
    clockNow = clockNow.add(const Duration(days: 30));
    await libRepo.softDeleteDocuments(<String>{dRestore});

    // Advance 1 more day: only dExp (>=31d) is expired while dRestore (1d) is not!
    clockNow = clockNow.add(const Duration(days: 1));
    await Future.wait(<Future<Object?>>[
      trashRepo.purgeExpiredBatch(nowMs: clockNow.millisecondsSinceEpoch, batchSize: 25),
      trashRepo.restoreItem(TrashItem(id: dRestore, title: 'RestoreDoc', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 1)),
      libRepo.mergeDocuments(<String>[dMergeA, dMergeB], name: 'MergedConcurrent', keepOriginals: false),
    ]);

    expect((await libRepo.getDocument(dRestore))?.title, 'RestoreDoc');
    expect((await trashRepo.watchTrashedItems().first).any((i) => i.id == dExp), isFalse);
    final LibraryInvariantReport inv = await runLibraryInvariants(db, vault);
    expect(inv.passed, isTrue, reason: inv.violations.join('\n'));
  });
}
