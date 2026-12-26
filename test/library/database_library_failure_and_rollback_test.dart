import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_file_ops.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

class _FaultOnNthWriteOps implements VaultFileOps {
  _FaultOnNthWriteOps(this._inner, {required this.failOnTempWriteNumber});

  final VaultFileOps _inner;
  final int failOnTempWriteNumber;
  int _tempWriteCount = 0;

  @override
  Future<VaultWriteHandle> openTempWrite(File tempFile) async {
    _tempWriteCount++;
    if (_tempWriteCount == failOnTempWriteNumber) {
      throw const FileSystemException('Simulated copy write failure');
    }
    return _inner.openTempWrite(tempFile);
  }

  @override
  Future<void> rename(File tempFile, File targetFile) =>
      _inner.rename(tempFile, targetFile);

  @override
  Future<void> ensureDir(Directory dir) => _inner.ensureDir(dir);

  @override
  Future<void> deleteFile(File file) => _inner.deleteFile(file);

  @override
  Future<void> deleteDirIfEmpty(Directory dir) => _inner.deleteDirIfEmpty(dir);

  @override
  Future<VaultFileStat?> statFile(File file) => _inner.statFile(file);

  @override
  Future<Uint8List> readAll(File file) => _inner.readAll(file);

  @override
  Stream<List<int>> openRead(File file) => _inner.openRead(file);

  @override
  Future<List<VaultListedFile>> listFilesRecursive(
    Directory rootDir, {
    required String relPrefix,
  }) => _inner.listFilesRecursive(rootDir, relPrefix: relPrefix);
}

void main() {
  test('forced mid-copy failure during duplicate and merge cleans up 100% of copied files', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_fail_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(11));

    final Vault normalVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository setupRepo = DatabaseLibraryRepository(
      db: db,
      vault: normalVault,
      idGenerator: ids,
    );

    final String d1 = ids.nextId();
    final String o1 = VaultLayout.pageOriginal(d1, ids.nextId());
    final String o2 = VaultLayout.pageOriginal(d1, ids.nextId());
    await normalVault.writeBytes(o1, Uint8List(300));
    await normalVault.writeBytes(o2, Uint8List(400));
    await setupRepo.createDocumentFromPageFiles(
      id: d1,
      title: 'Doc One',
      pages: <LibraryPageInput>[
        LibraryPageInput(originalRelPath: o1),
        LibraryPageInput(originalRelPath: o2),
      ],
    );

    final String d2 = ids.nextId();
    final String d2o1 = VaultLayout.pageOriginal(d2, ids.nextId());
    await normalVault.writeBytes(d2o1, Uint8List(250));
    await setupRepo.createDocumentFromPageFiles(
      id: d2,
      title: 'Doc Two',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: d2o1)],
    );
    await setupRepo.dispose();

    // Fault on 2nd copied page write (1st page was already copied to vault!).
    final Vault faultyVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      fileOps: _FaultOnNthWriteOps(const RealFileOps(), failOnTempWriteNumber: 2),
      idGenerator: ids,
    );
    final DatabaseLibraryRepository faultyRepo = DatabaseLibraryRepository(
      db: db,
      vault: faultyVault,
      idGenerator: ids,
    );
    addTearDown(() async {
      await faultyRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    await expectLater(
      faultyRepo.duplicateDocuments(<String>{d1}),
      throwsA(isA<AppException>()),
    );
    // Only the 2 original document dirs exist; 0 leaked files on disk!
    expect((await faultyRepo.listDocuments()).length, 2);
    expect(dirs.resolveVaultDir('docs').listSync().length, 2);

    // Next test merge failure rollback on fresh faulty vault
    final Vault mergeFaultVault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      fileOps: _FaultOnNthWriteOps(const RealFileOps(), failOnTempWriteNumber: 2),
      idGenerator: ids,
    );
    final DatabaseLibraryRepository mergeFaultRepo = DatabaseLibraryRepository(
      db: db,
      vault: mergeFaultVault,
      idGenerator: ids,
    );
    addTearDown(mergeFaultRepo.dispose);

    await expectLater(
      mergeFaultRepo.mergeDocuments(
        <String>[d1, d2],
        name: 'Failed Merge',
        keepOriginals: false,
      ),
      throwsA(isA<AppException>()),
    );
    expect((await mergeFaultRepo.listDocuments()).length, 2);
    expect(dirs.resolveVaultDir('docs').listSync().length, 2);
  });

  test('missing original fails NotFoundFailure and unlinks partial copies; missing thumb ignored (B4)', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_b4_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(22));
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

    final String dId = ids.nextId();
    final String p1 = ids.nextId();
    final String p2 = ids.nextId();
    final String o1 = VaultLayout.pageOriginal(dId, p1);
    final String o2 = VaultLayout.pageOriginal(dId, p2);
    final String t1 = VaultLayout.pageThumb(dId, p1);
    await vault.writeBytes(o1, Uint8List(100));
    await vault.writeBytes(o2, Uint8List(200));
    await vault.writeBytes(t1, Uint8List(50));

    await repo.createDocumentFromPageFiles(
      id: dId,
      title: 'Partial Missing Test',
      pages: <LibraryPageInput>[
        LibraryPageInput(originalRelPath: o1, thumbRelPath: t1),
        LibraryPageInput(originalRelPath: o2),
      ],
    );

    // Delete only thumbnail t1 -> duplicate still succeeds with thumbRelPath == null
    await vault.delete(t1);
    final dupOk = await repo.duplicateDocuments(<String>{dId});
    expect(dupOk, hasLength(1));
    final dupPages = await repo.listPages(dupOk.first.id);
    expect(dupPages.first.thumbRelPath, isNull);

    // Delete page 2 original file -> duplicate fails NotFoundFailure AND rolls back page 1 copy!
    await vault.delete(o2);
    await expectLater(
      repo.duplicateDocuments(<String>{dId}),
      throwsA(
        isA<AppException>().having((e) => e.failure, 'failure', isA<NotFoundFailure>()),
      ),
    );
    expect((await repo.listDocuments()).length, 2); // source + dupOk only
    expect(dirs.resolveVaultDir('docs').listSync().length, 2);
  });

  test('DB commit PK collision rolls back copied files cleanly', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_pk_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(33));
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

    final String existingId = ids.nextId();
    final String o = VaultLayout.pageOriginal(existingId, ids.nextId());
    await vault.writeBytes(o, Uint8List(120));
    await repo.createDocumentFromPageFiles(
      id: existingId,
      title: 'Existing',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: o)],
    );

    final String srcId = ids.nextId();
    final String so = VaultLayout.pageOriginal(srcId, ids.nextId());
    await vault.writeBytes(so, Uint8List(140));
    await repo.createDocumentFromPageFiles(
      id: srcId,
      title: 'Source',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: so)],
    );

    // Force preallocated ID collision with existingId
    await expectLater(
      repo.duplicateDocuments(<String>{srcId}, preallocatedDocIds: <String>[existingId]),
      throwsA(isA<AppException>()),
    );
    expect((await repo.listDocuments()).length, 2);
    expect(dirs.resolveVaultDir('docs').listSync().length, 2);
  });
}
