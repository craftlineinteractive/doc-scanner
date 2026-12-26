import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_file_ops.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_orphans.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/dev/library/library_selftest.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:docscanner/features/trash/domain/trash_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

void main() {
  test('300-op deterministic random library sequence passes all 6 invariants every 10 ops', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_rand300_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final Random rng = Random(4242);
    final IdGenerator ids = IdGenerator(rng);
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
    );
    addTearDown(() async {
      await repo.dispose();
      await db.close();
      await temp.dispose();
    });

    int seq = 0;

    Future<void> safeRun(Future<void> Function() block) async {
      try {
        await block();
      } on AppException {
        // Expected on random duplicate name / validation / not-found collisions.
      }
    }

    for (int step = 1; step <= 300; step++) {
      seq++;
      final int op = rng.nextInt(13);
      final List<ScanFolder> folders = await repo.listFolders();
      final List<ScanDocument> docs = await repo.listDocuments();

      switch (op) {
        case 0: // Create folder
          await safeRun(
            () => repo.createFolder(
              name: 'F_${seq % 20}_${rng.nextInt(100)}',
              categoryColorKey: 'indigo',
              iconKey: 'folder',
            ),
          );
          break;
        case 1: // Rename / restyle folder
          if (folders.isNotEmpty) {
            final f = folders[rng.nextInt(folders.length)];
            await safeRun(
              () => repo.updateFolderStyle(
                f.id,
                name: 'FR_${seq}_${rng.nextInt(50)}',
                categoryColorKey: 'teal',
                iconKey: 'work',
              ),
            );
          }
          break;
        case 2: // Soft delete folder
          if (folders.length > 2) {
            final f = folders[rng.nextInt(folders.length)];
            await repo.softDeleteFolder(f.id);
          }
          break;
        case 3: // Create 1..3 page document with real vault files
        case 4:
          final String docId = ids.nextId();
          final int pageCount = 1 + rng.nextInt(3);
          final List<LibraryPageInput> pages = <LibraryPageInput>[];
          for (int p = 0; p < pageCount; p++) {
            final String pId = ids.nextId();
            final String orig = VaultLayout.pageOriginal(docId, pId);
            final String? proc = rng.nextBool()
                ? VaultLayout.pageProcessed(docId, pId)
                : null;
            await vault.writeBytes(orig, Uint8List(80 + rng.nextInt(200)));
            if (proc != null) {
              await vault.writeBytes(proc, Uint8List(40 + rng.nextInt(100)));
            }
            pages.add(
              LibraryPageInput(
                originalRelPath: orig,
                processedRelPath: proc,
              ),
            );
          }
          final String? targetFolder =
              folders.isNotEmpty && rng.nextBool()
                  ? folders[rng.nextInt(folders.length)].id
                  : null;
          await repo.createDocumentFromPageFiles(
            id: docId,
            title: 'Doc_${seq}_${rng.nextInt(999)}',
            folderId: targetFolder,
            pages: pages,
          );
          break;
        case 5: // Rename doc
          if (docs.isNotEmpty) {
            final d = docs[rng.nextInt(docs.length)];
            await safeRun(
              () => repo.renameDocument(d.id, 'Renamed_${seq}_${rng.nextInt(30)}'),
            );
          }
          break;
        case 6: // Move docs
          if (docs.isNotEmpty) {
            final d = docs[rng.nextInt(docs.length)];
            final String? dest =
                folders.isNotEmpty && rng.nextBool()
                    ? folders[rng.nextInt(folders.length)].id
                    : null;
            await repo.moveDocuments(<String>{d.id}, dest);
          }
          break;
        case 7: // Toggle fav / lock / markOpened
          if (docs.isNotEmpty) {
            final d = docs[rng.nextInt(docs.length)];
            await repo.toggleFavourite(<String>{d.id});
            await repo.setLocked(<String>{d.id}, rng.nextBool());
            await repo.markOpened(d.id);
          }
          break;
        case 8: // Duplicate
          if (docs.isNotEmpty && docs.length < 40) {
            final d = docs[rng.nextInt(docs.length)];
            await safeRun(() => repo.duplicateDocuments(<String>{d.id}));
          }
          break;
        case 9: // Merge 2 docs
          if (docs.length >= 2 && docs.length < 40) {
            final d1 = docs[rng.nextInt(docs.length)];
            final d2 = docs[rng.nextInt(docs.length)];
            if (d1.id != d2.id) {
              await safeRun(
                () => repo.mergeDocuments(
                  <String>[d1.id, d2.id],
                  name: 'Merged_$seq',
                  keepOriginals: rng.nextBool(),
                ),
              );
            }
          }
          break;
        case 10: // Soft delete doc
          if (docs.isNotEmpty) {
            final d = docs[rng.nextInt(docs.length)];
            await repo.softDeleteDocuments(<String>{d.id});
          }
          break;
        case 11: // Undo last
          await repo.undoLast();
          break;
        case 12: // Restore random trashed item
          final trashed = await db.trashDao.listTrashed();
          if (trashed.documents.isNotEmpty) {
            await repo.restoreDocuments(<String>{trashed.documents.first.id});
          } else if (trashed.folders.isNotEmpty) {
            await repo.restoreFolder(trashed.folders.first.id);
          }
          break;
      }

      if (step % 10 == 0) {
        final LibraryInvariantReport rep = await runLibraryInvariants(
          db,
          vault,
        );
        expect(
          rep.passed,
          isTrue,
          reason: 'Invariant failed at step $step: ${rep.violations}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('wipeDevSeededLibrary removes ONLY dead5eed items while keeping user docs, and runLibrarySelfTest passes', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_wipe_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(88));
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
    );
    addTearDown(() async {
      await repo.dispose();
      await db.close();
      await temp.dispose();
    });

    final userFolder = await repo.createFolder(
      name: 'My Real Folder',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    );
    final String uId = ids.nextId();
    final String uOrig = VaultLayout.pageOriginal(uId, ids.nextId());
    await vault.writeBytes(uOrig, Uint8List(512));
    final userDoc = await repo.createDocumentFromPageFiles(
      id: uId,
      title: 'Passport Real',
      folderId: userFolder.id,
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: uOrig)],
    );

    final SeedResult seeded = await seedDevLibrary(db, vault, docCount: 25);
    expect(seeded.docsAffected, 25);
    expect((await repo.listDocuments()).length, 26);

    final SeedResult wiped = await wipeDevSeededLibrary(db, vault);
    expect(wiped.docsAffected, 25);
    expect((await repo.listDocuments()).map((d) => d.id), <String>[userDoc.id]);
    expect((await repo.listFolders()).map((f) => f.id), <String>[userFolder.id]);
    expect(await vault.exists(uOrig), isTrue);

    final LibrarySelfTestReport selfReport = await runLibrarySelfTest(
      cacheRoot: Directory('${temp.dir.path}${Platform.pathSeparator}cache'),
      freeSpace: const _UnlimitedFreeSpaceSource(),
    );
    expect(selfReport.passed, isTrue, reason: selfReport.failedStep);
  });

  test('simulated crash between DB hard-delete commit and file unlink leaves 0 missing-file rows and reports orphan warnings', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'kill_crash_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(777));
    final Vault normalVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(
      db: db,
      vault: normalVault,
      idGenerator: ids,
    );
    addTearDown(() async {
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final List<String> docIds = <String>[];
    for (int i = 0; i < 3; i++) {
      final String dId = ids.nextId();
      final String pId = ids.nextId();
      final String orig = VaultLayout.pageOriginal(dId, pId);
      await normalVault.writeBytes(orig, Uint8List(64));
      await libRepo.createDocumentFromPageFiles(
        id: dId,
        title: 'Kill Doc $i',
        pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: orig)],
      );
      docIds.add(dId);
    }
    await libRepo.softDeleteDocuments(docIds.toSet());

    // Simulate process kill after DB hard-delete commits and 1 of 3 files unlinks.
    final _AbortAfterOneDeleteFileOps crashOps = _AbortAfterOneDeleteFileOps();
    final Vault crashVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      fileOps: crashOps,
      idGenerator: ids,
    );
    final DatabaseTrashRepository crashTrash = DatabaseTrashRepository(
      db: db,
      vault: crashVault,
    );
    addTearDown(crashTrash.dispose);

    final List<TrashItem> items = <TrashItem>[
      for (final String dId in docIds)
        TrashItem(
          id: dId,
          title: 'Kill Doc',
          pageCount: 1,
          typeBadge: 'A4 PDF',
          deletedLabel: 'Now',
          shortDeletedLabel: 'Now',
          daysLeft: 30,
        ),
    ];
    final TrashDeleteResult res = await crashTrash.hardDeleteItems(items);
    expect(res.deletedDocuments, 3);
    expect(res.deletedFiles, 1);
    expect(res.vaultFailures, 2);

    // Immediately after relaunch (within 1h grace): 0 invariant violations (0 rows missing files),
    // 2 orphan files classified cleanly as within-grace warnings.
    final List<VaultListedFile> filesOnDisk = await normalVault.listAreaFiles(
      kVaultDocsDir,
    );
    final int fileTs = filesOnDisk.first.modifiedAtMs;
    final LibraryInvariantReport immediate = await runLibraryInvariants(
      db,
      normalVault,
      clockMs: () => fileTs + 1000,
    );
    expect(immediate.passed, isTrue);
    expect(immediate.violations, isEmpty);
    expect(immediate.withinGraceOrphanCount, 2);
    expect(immediate.staleOrphanCount, 0);
    expect(immediate.warnings, isNotEmpty);

    // After grace window elapses: still passed, 2 orphans classified as stale warnings.
    final LibraryInvariantReport aged = await runLibraryInvariants(
      db,
      normalVault,
      clockMs: () => fileTs + kDefaultOrphanGraceMs + 1000,
    );
    expect(aged.passed, isTrue);
    expect(aged.withinGraceOrphanCount, 0);
    expect(aged.staleOrphanCount, 2);
  });

  test('missing physical file for an existing DB page row fails runLibraryInvariants', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'dangling_row_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(778));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      idGenerator: ids,
    );
    addTearDown(() async {
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String dId = ids.nextId();
    final String orig = VaultLayout.pageOriginal(dId, ids.nextId());
    await vault.writeBytes(orig, Uint8List(64));
    await libRepo.createDocumentFromPageFiles(
      id: dId,
      title: 'Dangling Row',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: orig)],
    );

    // Physically delete page file behind DB's back -> MUST be a hard FAIL violation.
    await vault.delete(orig);
    final LibraryInvariantReport rep = await runLibraryInvariants(db, vault);
    expect(rep.passed, isFalse);
    expect(
      rep.violations.any((String v) => v.contains('Missing original file for page')),
      isTrue,
    );
  });
}

class _AbortAfterOneDeleteFileOps extends RealFileOps {
  int _deleteCount = 0;

  @override
  Future<void> deleteFile(File file) async {
    if (file.path.endsWith('.jpg') || file.path.contains('${Platform.pathSeparator}docs${Platform.pathSeparator}')) {
      _deleteCount++;
      if (_deleteCount > 1) {
        throw const FileSystemException('Simulated crash before file unlink');
      }
    }
    await super.deleteFile(file);
  }
}
