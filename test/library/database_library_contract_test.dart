import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'library_repository_contract.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();

  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

void main() {
  late Vault currentVault;
  late IdGenerator pageIds;

  defineLibraryRepositoryContractSuite(
    suiteName: 'DatabaseLibraryRepository Contract',
    supportsDbRestore: true,
    createRepository: ({DateTime Function()? clock}) async {
      final TempDirScope temp = await TempDirScope.create(prefix: 'db_contract_');
      final AppDirectories dirs = AppDirectories.fromRoots(
        supportDir: temp.subDir('support', create: true),
        cacheDir: temp.subDir('cache', create: true),
      );
      await dirs.ensureVaultInitialized();
      final IdGenerator ids = IdGenerator(Random(101));
      pageIds = IdGenerator(Random(202));
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const _UnlimitedFreeSpaceSource(),
        idGenerator: ids,
      );
      currentVault = vault;
      final DateTime Function() effectiveClock =
          clock ?? () => DateTime(2026, 11, 10, 12, 0);
      final AppDatabase db = AppDatabase(
        NativeDatabase.memory(setup: registerNaturalOrder),
        clock: effectiveClock,
        idGenerator: ids,
      );
      final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
        db: db,
        vault: vault,
        clock: effectiveClock,
        idGenerator: ids,
      );
      addTearDown(() async {
        await repo.dispose();
        await db.close();
        await temp.dispose();
      });
      return repo;
    },
    seedPages: (String _, int pageCount) async {
      final String ownerId = pageIds.nextId();
      final List<LibraryPageInput> list = <LibraryPageInput>[];
      for (int i = 0; i < pageCount; i++) {
        final String pId = pageIds.nextId();
        final String orig = VaultLayout.pageOriginal(ownerId, pId);
        final String thumb = VaultLayout.pageThumb(ownerId, pId);
        final int size = 1024 * (i + 1);
        await currentVault.writeBytes(orig, Uint8List(size));
        await currentVault.writeBytes(thumb, Uint8List(64));
        list.add(
          LibraryPageInput(
            originalRelPath: orig,
            thumbRelPath: thumb,
            widthPx: 1200,
            heightPx: 1600,
            sizeBytes: size,
          ),
        );
      }
      return list;
    },
  );

  test('duplicate & merge cancellation cleans copied files cleanly', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'db_cancel_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(303));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      idGenerator: ids,
      perFileDelay: const Duration(milliseconds: 25),
    );
    addTearDown(() async {
      await repo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String d1 = ids.nextId();
    final String p1 = ids.nextId();
    final String p2 = ids.nextId();
    final String o1 = VaultLayout.pageOriginal(d1, p1);
    final String o2 = VaultLayout.pageOriginal(d1, p2);
    await vault.writeBytes(o1, Uint8List(500));
    await vault.writeBytes(o2, Uint8List(500));
    await repo.createDocumentFromPageFiles(
      id: d1,
      title: 'Two Page Source',
      pages: <LibraryPageInput>[
        LibraryPageInput(originalRelPath: o1),
        LibraryPageInput(originalRelPath: o2),
      ],
    );

    final CancellationToken token = CancellationToken();
    Future<void>.delayed(const Duration(milliseconds: 30), token.cancel);
    await expectLater(
      repo.duplicateDocuments(<String>{d1}, cancelToken: token),
      throwsA(
        isA<AppException>().having((e) => e.failure, 'failure', isA<CancelledFailure>()),
      ),
    );

    // Only the source document & its 2 files exist on disk (no leaked copy).
    expect((await repo.listDocuments()).length, 1);
    expect(await repo.totalActiveSizeBytes(), 1000);
    expect(dirs.resolveVaultDir('docs').listSync().length, 1);
  });
}
