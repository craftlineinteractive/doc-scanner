import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_file_ops.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_locks.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/storage_check.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';

class _FixedFreeSpaceSource implements FreeSpaceSource {
  const _FixedFreeSpaceSource(this.bytes);
  final int? bytes;

  @override
  Future<int?> freeBytes() async => bytes;
}

class _FaultInjectingFileOps implements VaultFileOps {
  _FaultInjectingFileOps(
    this._inner, {
    this.failRenameOnCall,
    this.failWriteAfterBytes,
    this.writeException,
    this.onTempCreated,
  });

  final VaultFileOps _inner;
  final int? failRenameOnCall;
  final int? failWriteAfterBytes;
  final Object? writeException;
  final void Function(File tempFile)? onTempCreated;

  int _renameCalls = 0;

  @override
  Future<VaultWriteHandle> openTempWrite(File tempFile) async {
    onTempCreated?.call(tempFile);
    final VaultWriteHandle handle = await _inner.openTempWrite(tempFile);
    if (failWriteAfterBytes == null && writeException == null) {
      return handle;
    }
    return _FaultWriteHandle(
      handle,
      failAfterBytes: failWriteAfterBytes,
      writeException: writeException,
    );
  }

  @override
  Future<void> rename(File source, File target) async {
    _renameCalls++;
    if (failRenameOnCall != null && _renameCalls == failRenameOnCall) {
      throw const FileSystemException('Injected rename failure');
    }
    await _inner.rename(source, target);
  }

  @override
  Future<void> deleteFile(File file) => _inner.deleteFile(file);

  @override
  Future<void> ensureDir(Directory dir) => _inner.ensureDir(dir);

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

class _FaultWriteHandle implements VaultWriteHandle {
  _FaultWriteHandle(
    this._inner, {
    this.failAfterBytes,
    this.writeException,
  });

  final VaultWriteHandle _inner;
  final int? failAfterBytes;
  final Object? writeException;
  int _written = 0;

  @override
  Future<void> add(List<int> bytes) async {
    _written += bytes.length;
    if (failAfterBytes != null && _written > failAfterBytes!) {
      throw writeException ?? const FileSystemException('Injected write failure');
    }
    await _inner.add(bytes);
  }

  @override
  Future<void> flush() => _inner.flush();

  @override
  Future<void> close() => _inner.close();
}

void main() {
  late TempDirScope scope;
  late AppDirectories dirs;
  late IdGenerator ids;

  const String docA = '0000000000000000000000000000000a';
  const String docB = '0000000000000000000000000000000b';
  const String page1 = '11111111111111111111111111111111';
  const String page2 = '22222222222222222222222222222222';
  const String page3 = '33333333333333333333333333333333';

  setUp(() async {
    scope = await TempDirScope.create(prefix: 'vault_ops_');
    dirs = AppDirectories.fromRoots(
      supportDir: scope.subDir('support', create: true),
      cacheDir: scope.subDir('cache', create: true),
    );
    ids = IdGenerator(Random(42));
  });

  tearDown(() async {
    AppLogger.resetInstance();
    await scope.dispose();
  });

  Vault makeVault({
    FreeSpaceSource freeSpace = const _FixedFreeSpaceSource(
      500 * 1024 * 1024,
    ),
    VaultFileOps fileOps = const RealFileOps(),
  }) {
    return Vault(
      directories: dirs,
      freeSpaceSource: freeSpace,
      fileOps: fileOps,
      idGenerator: ids,
    );
  }

  group('Vault atomic writes & fault injection', () {
    test('stages temp inside vault/tmp, removes it on completion, and allows empty file', () async {
      final List<File> observedTemps = <File>[];
      final Vault vault = makeVault(
        fileOps: _FaultInjectingFileOps(
          const RealFileOps(),
          onTempCreated: observedTemps.add,
        ),
      );
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');

      await vault.writeBytes(rel, Uint8List.fromList(<int>[1, 2, 3, 4]));
      expect(observedTemps, hasLength(1));
      expect(
        observedTemps.single.path.contains('${Platform.pathSeparator}tmp${Platform.pathSeparator}'),
        isTrue,
      );
      expect(observedTemps.single.path.endsWith('.part'), isTrue);
      expect(await observedTemps.single.exists(), isFalse);
      expect(await vault.readBytes(rel), Uint8List.fromList(<int>[1, 2, 3, 4]));

      // Empty file write is valid and replaces target cleanly.
      final String relEmpty = VaultLayout.pageThumb(docA, page1);
      await vault.writeBytes(relEmpty, Uint8List(0));
      expect(await vault.exists(relEmpty), isTrue);
      expect(await vault.lengthOf(relEmpty), 0);
      expect(await vault.readBytes(relEmpty), isEmpty);
    });

    test('failing rename preserves prior target bytes and deletes temp file', () async {
      final Vault healthy = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');
      final Uint8List originalBytes = Uint8List.fromList(<int>[9, 8, 7]);
      await healthy.writeBytes(rel, originalBytes);

      final Vault faulty = makeVault(
        fileOps: _FaultInjectingFileOps(
          const RealFileOps(),
          failRenameOnCall: 1,
        ),
      );
      await expectLater(
        faulty.writeBytes(rel, Uint8List.fromList(<int>[1, 1, 1, 1])),
        throwsA(isA<AppException>()),
      );

      expect(await healthy.readBytes(rel), originalBytes);
      expect(await healthy.listAreaFiles(kVaultTmpDir), isEmpty);
    });

    test('stream failure halfway leaves no target and no temp file', () async {
      final Vault vault = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page2, 'png');

      final Stream<List<int>> failingStream = () async* {
        yield <int>[10, 20, 30];
        throw const FileSystemException('Mid-stream drop');
      }();

      await expectLater(
        vault.writeStream(rel, failingStream),
        throwsA(isA<AppException>()),
      );
      expect(await vault.exists(rel), isFalse);
      expect(await vault.listAreaFiles(kVaultTmpDir), isEmpty);
    });

    test('maps osError 28 (ENOSPC) and 112 (ERROR_DISK_FULL) to StorageFullFailure', () async {
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');
      for (final int code in <int>[28, 112]) {
        final Vault vault = makeVault(
          fileOps: _FaultInjectingFileOps(
            const RealFileOps(),
            failWriteAfterBytes: 2,
            writeException: FileSystemException(
              'Disk full',
              '/',
              OSError('Disk full', code),
            ),
          ),
        );
        await expectLater(
          vault.writeBytes(rel, Uint8List.fromList(<int>[1, 2, 3, 4, 5])),
          throwsA(
            predicate<Object>(
              (Object e) =>
                  e is AppException && e.failure is StorageFullFailure,
            ),
          ),
        );
        expect(await makeVault().listAreaFiles(kVaultTmpDir), isEmpty);
      }
    });

    test('enforces maxBytes on write/read and expectedBytes exact match', () async {
      final Vault vault = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page1, 'webp');

      await expectLater(
        vault.writeBytes(rel, Uint8List(10), maxBytes: 8),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is ValidationFailure,
          ),
        ),
      );
      await expectLater(
        vault.writeStream(
          rel,
          Stream<List<int>>.fromIterable(<List<int>>[
            <int>[1, 2, 3],
            <int>[4, 5, 6],
          ]),
          maxBytes: 4,
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is ValidationFailure,
          ),
        ),
      );
      await expectLater(
        vault.writeStream(
          rel,
          Stream<List<int>>.value(<int>[1, 2, 3]),
          expectedBytes: 5,
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is ValidationFailure,
          ),
        ),
      );
      expect(await vault.exists(rel), isFalse);

      // Write valid 12 bytes, then verify maxBytes enforcement on read.
      await vault.writeBytes(rel, Uint8List(12));
      await expectLater(
        vault.readBytes(rel, maxBytes: 8),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is ValidationFailure,
          ),
        ),
      );
    });

    test('20 concurrent writes to same path serialize cleanly with no mixed bytes', () async {
      final Vault vault = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');

      await Future.wait<void>(<Future<void>>[
        for (int i = 0; i < 20; i++)
          vault.writeStream(
            rel,
            Stream<List<int>>.fromIterable(<List<int>>[
              List<int>.filled(64, i),
              List<int>.filled(64, i),
            ]),
            expectedBytes: 128,
          ),
      ]);

      final Uint8List result = await vault.readBytes(rel);
      expect(result.length, 128);
      final int firstByte = result.first;
      expect(result.every((int b) => b == firstByte), isTrue);
      expect(await vault.listAreaFiles(kVaultTmpDir), isEmpty);
    });

    test('200 concurrent writes to distinct paths succeed atomically', () async {
      final Vault vault = makeVault();
      final List<String> rels = <String>[
        for (int i = 0; i < 200; i++)
          VaultLayout.pageOriginal(
            docA,
            i.toRadixString(16).padLeft(32, '0'),
            'jpg',
          ),
      ];

      await Future.wait<void>(<Future<void>>[
        for (int i = 0; i < 200; i++)
          vault.writeBytes(rels[i], Uint8List.fromList(<int>[i & 0xFF, i >> 8])),
      ]);

      for (int i = 0; i < 200; i++) {
        final Uint8List read = await vault.readBytes(rels[i]);
        expect(read, Uint8List.fromList(<int>[i & 0xFF, i >> 8]));
      }
      expect(await vault.listAreaFiles(kVaultTmpDir), isEmpty);
    });

    test('atomic overwrite replaces existing target even on Windows host', () async {
      final Vault vault = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');
      await vault.writeBytes(rel, Uint8List.fromList(<int>[1, 2, 3, 4]));
      await vault.writeBytes(rel, Uint8List.fromList(<int>[9, 8]));
      expect(await vault.readBytes(rel), Uint8List.fromList(<int>[9, 8]));
    });
  });

  group('Vault reads, deletes, copies & free-space rules', () {
    test('missing read fails with NotFoundFailure', () async {
      final Vault vault = makeVault();
      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');
      await expectLater(
        vault.readBytes(rel),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is NotFoundFailure,
          ),
        ),
      );
      await expectLater(
        vault.openRead(rel).toList(),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is NotFoundFailure,
          ),
        ),
      );
    });

    test('deleteMany counts present/missing, prunes empty doc dirs, never removes vault roots', () async {
      final Vault vault = makeVault();
      final String p1 = VaultLayout.pageOriginal(docA, page1, 'jpg');
      final String p2 = VaultLayout.pageThumb(docA, page1);
      final String pMissing = VaultLayout.pageOriginal(docA, page2, 'jpg');

      await vault.writeBytes(p1, Uint8List.fromList(<int>[1]));
      await vault.writeBytes(p2, Uint8List.fromList(<int>[2]));

      final DeleteReport report = await vault.deleteMany(<String>[
        p1,
        p2,
        pMissing,
      ]);
      expect(report.deleted, 2);
      expect(report.missing, 1);
      expect(report.failed, 0);

      expect(
        await dirs.resolveVaultDir(VaultLayout.documentDir(docA)).exists(),
        isFalse,
      );
      expect(
        await dirs.resolveVaultDir(VaultLayout.documentThumbDir(docA)).exists(),
        isFalse,
      );
      expect(await dirs.resolveVaultDir(kVaultDocsDir).exists(), isTrue);
      expect(await dirs.resolveVaultDir(kVaultThumbsDir).exists(), isTrue);
      expect(await dirs.vaultDir.exists(), isTrue);
    });

    test('deleteDocumentDir deletes doc & thumb trees safely', () async {
      final Vault vault = makeVault();
      final String d1 = VaultLayout.pageOriginal(docA, page1, 'jpg');
      final String t1 = VaultLayout.pageThumb(docA, page1);
      final String otherDoc = VaultLayout.pageOriginal(docB, page1, 'jpg');

      await vault.writeBytes(d1, Uint8List.fromList(<int>[1, 2]));
      await vault.writeBytes(t1, Uint8List.fromList(<int>[3, 4]));
      await vault.writeBytes(otherDoc, Uint8List.fromList(<int>[5, 6]));

      await vault.deleteDocumentDir(docA);
      expect(await vault.exists(d1), isFalse);
      expect(await vault.exists(t1), isFalse);
      expect(await vault.exists(otherDoc), isTrue);
    });

    test('copyFile overwrites existing target and copyMany rolls back on 3rd failure', () async {
      final Vault vault = makeVault();
      final String src1 = VaultLayout.pageOriginal(docA, page1, 'jpg');
      final String src2 = VaultLayout.pageOriginal(docA, page2, 'jpg');
      final String srcMissing = VaultLayout.pageOriginal(docA, page3, 'jpg');

      final String dst1 = VaultLayout.pageOriginal(docB, page1, 'jpg');
      final String dst2 = VaultLayout.pageOriginal(docB, page2, 'jpg');
      final String dst3 = VaultLayout.pageOriginal(docB, page3, 'jpg');

      await vault.writeBytes(src1, Uint8List.fromList(<int>[10, 11]));
      await vault.writeBytes(src2, Uint8List.fromList(<int>[20, 21]));
      await vault.writeBytes(dst1, Uint8List.fromList(<int>[99]));

      // Single copy overwrite replaces atomically.
      await vault.copyFile(src1, dst1);
      expect(await vault.readBytes(dst1), Uint8List.fromList(<int>[10, 11]));
      await vault.delete(dst1);

      // copyMany fails on 3rd missing item and deletes copies 1 and 2.
      await expectLater(
        vault.copyMany(<(String, String)>[
          (src1, dst1),
          (src2, dst2),
          (srcMissing, dst3),
        ]),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is NotFoundFailure,
          ),
        ),
      );
      expect(await vault.exists(dst1), isFalse);
      expect(await vault.exists(dst2), isFalse);
      expect(await vault.exists(dst3), isFalse);
    });

    test('low free space throws StorageFullFailure and writes nothing; unknown logs once', () async {
      final FakeLogger logger = FakeLogger();
      AppLogger.instance = logger;

      final String rel = VaultLayout.pageOriginal(docA, page1, 'jpg');
      final Vault lowSpaceVault = makeVault(
        freeSpace: const _FixedFreeSpaceSource(kDefaultStorageReserveBytes - 1),
      );
      await expectLater(
        lowSpaceVault.writeBytes(rel, Uint8List.fromList(<int>[1, 2, 3])),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is StorageFullFailure,
          ),
        ),
      );
      expect(await lowSpaceVault.exists(rel), isFalse);

      // Unknown free space permits writes and logs warning once per run.
      final Vault unknownVault = makeVault(
        freeSpace: const UnknownFreeSpace(),
      );
      await unknownVault.writeBytes(rel, Uint8List.fromList(<int>[7, 8]));
      await unknownVault.writeBytes(
        VaultLayout.pageThumb(docA, page1),
        Uint8List.fromList(<int>[9]),
      );
      expect(await unknownVault.exists(rel), isTrue);
      final int warningCount = logger.capturedEntries
          .where((LogEntry e) => e.level == LogLevel.warning)
          .length;
      expect(warningCount, 1);
    });
  });
}
