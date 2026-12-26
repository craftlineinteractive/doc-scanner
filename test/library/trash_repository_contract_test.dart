import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_file_ops.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:docscanner/features/trash/domain/trash_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFree implements FreeSpaceSource {
  const _UnlimitedFree();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

class _FailingDeleteFileOps extends RealFileOps {
  const _FailingDeleteFileOps();
  @override
  Future<void> deleteFile(File file) async {
    throw const FileSystemException('Simulated EACCES unlink failure');
  }
}

void main() {
  test('InMemoryTrashRepository starts empty (contract)', () {
    const TrashRepository repo = InMemoryTrashRepository();
    expect(repo.getTrashItems(), isEmpty);
  });

  test('DatabaseTrashRepository hardDeleteItems & emptyTrash remove DB rows first, unlink Vault files & dirs, and refuse active items all-or-nothing', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'tr_contract_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(81));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final DateTime now = DateTime(2026, 3, 1);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      clock: () => now,
      idGenerator: ids,
    );
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(
      db: db,
      vault: vault,
      clock: () => now,
    );
    addTearDown(() async {
      await trashRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String activeId = ids.nextId();
    final String trashedId = ids.nextId();
    final String relA = VaultLayout.pageOriginal(activeId, ids.nextId());
    final String relT = VaultLayout.pageOriginal(trashedId, ids.nextId());
    await vault.writeBytes(relA, Uint8List(32));
    await vault.writeBytes(relT, Uint8List(32));

    await libRepo.createDocumentFromPageFiles(
      id: activeId,
      title: 'KeepActive',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: relA)],
    );
    await libRepo.createDocumentFromPageFiles(
      id: trashedId,
      title: 'TrashMe',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: relT)],
    );
    await libRepo.softDeleteDocuments(<String>{trashedId});

    // Mixed trashed + active is refused without removing anything.
    final TrashDeleteResult refused = await trashRepo.hardDeleteItems(<TrashItem>[
      TrashItem(id: trashedId, title: 'TrashMe', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30),
      TrashItem(id: activeId, title: 'KeepActive', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30),
    ]);
    expect(refused.refused, isTrue);
    expect(await vault.exists(relT), isTrue);

    // Deleting only the trashed doc commits DB delete & removes Vault file + empty parent dir.
    final TrashDeleteResult ok = await trashRepo.hardDeleteItems(<TrashItem>[
      TrashItem(id: trashedId, title: 'TrashMe', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30),
    ]);
    expect(ok.refused, isFalse);
    expect(ok.deletedDocuments, 1);
    expect(ok.deletedFiles, 1);
    expect(await vault.exists(relT), isFalse);
    expect(dirs.resolveVaultDir('$kVaultDocsDir/$trashedId').existsSync(), isFalse);
    expect(await vault.exists(relA), isTrue);
  });

  test('DatabaseTrashRepository tolerates Vault file delete failure after DB commit without throwing', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'tr_iofail_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(82));
    final Vault writeVault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final Vault failDeleteVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFree(),
      fileOps: const _FailingDeleteFileOps(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(db: db, vault: writeVault, idGenerator: ids);
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(db: db, vault: failDeleteVault);
    addTearDown(() async {
      await trashRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String dId = ids.nextId();
    final String rel = VaultLayout.pageOriginal(dId, ids.nextId());
    await writeVault.writeBytes(rel, Uint8List(32));
    await libRepo.createDocumentFromPageFiles(
      id: dId,
      title: 'LockedFile',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
    );
    await libRepo.softDeleteDocuments(<String>{dId});

    final TrashDeleteResult res = await trashRepo.emptyTrash();
    expect(res.refused, isFalse);
    expect(res.deletedDocuments, 1);
    expect(res.vaultFailures, 1);
    expect((await trashRepo.watchTrashedItems().first), isEmpty);
  });
}
