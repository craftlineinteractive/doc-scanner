import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/pages_dao.dart';
import 'package:docscanner/core/database/daos/trash_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_file_ops.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/storage/vault_maintenance.dart';
import 'package:docscanner/core/storage/vault_orphans.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';
import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');

class _MemReferencedPathsSource implements ReferencedPathsSource {
  _MemReferencedPathsSource(this.paths);
  Set<String> paths;

  @override
  Future<Set<String>> allReferencedRelPaths() async => paths;
}

class _CountingMaintenance extends VaultMaintenance {
  _CountingMaintenance({
    required super.directories,
    required super.vault,
  });

  int cleanCalls = 0;

  @override
  Future<TempCleanupReport> cleanStaleTemp({
    DateTime? now,
    int maxAgeMs = kDefaultStaleTempMaxAgeMs,
  }) async {
    cleanCalls++;
    return const TempCleanupReport(deleted: 0, failed: 0);
  }
}

class _BoundaryFileOps extends RealFileOps {
  _BoundaryFileOps({
    this.failDeletePaths = const <String>{},
    this.mtimeOverridesMs = const <String, int>{},
    this.onBeforeStatOrphan,
  });

  final Set<String> failDeletePaths;
  final Map<String, int> mtimeOverridesMs;
  final Future<void> Function(File file)? onBeforeStatOrphan;

  @override
  Future<VaultFileStat?> statFile(File file) async {
    await onBeforeStatOrphan?.call(file);
    final VaultFileStat? st = await super.statFile(file);
    if (st == null) return null;
    final int? forced = mtimeOverridesMs[file.path];
    return forced == null
        ? st
        : VaultFileStat(sizeBytes: st.sizeBytes, modifiedAtMs: forced);
  }

  @override
  Future<List<VaultListedFile>> listFilesRecursive(
    Directory rootDir, {
    required String relPrefix,
  }) async {
    final List<VaultListedFile> raw = await super.listFilesRecursive(
      rootDir,
      relPrefix: relPrefix,
    );
    return raw.map((VaultListedFile f) {
      final String fullPath = '${rootDir.path}${Platform.pathSeparator}'
          '${f.relPath.substring(relPrefix.length + 1).replaceAll('/', Platform.pathSeparator)}';
      final int? forced = mtimeOverridesMs[fullPath];
      return forced == null
          ? f
          : VaultListedFile(
              relPath: f.relPath,
              sizeBytes: f.sizeBytes,
              modifiedAtMs: forced,
            );
    }).toList();
  }

  @override
  Future<void> deleteFile(File file) async {
    if (failDeletePaths.contains(file.path)) {
      throw const FileSystemException('Injected delete error');
    }
    await super.deleteFile(file);
  }
}

void main() {
  late TempDirScope scope;
  late AppDirectories dirs;
  late Vault vault;
  late int clockMs;

  setUp(() async {
    scope = await TempDirScope.create(prefix: 'vault_maint_');
    dirs = AppDirectories.fromRoots(
      supportDir: scope.subDir('support', create: true),
      cacheDir: scope.subDir('cache', create: true),
    );
    vault = Vault(
      directories: dirs,
      freeSpaceSource: const UnknownFreeSpace(),
      idGenerator: IdGenerator(Random(7)),
    );
    clockMs = 1700000000000;
  });

  tearDown(() async {
    AppLogger.resetInstance();
    await scope.dispose();
  });

  group('Pure orphan & dangling detection rules', () {
    test('enforces 1h exact ms boundary, page-file filter & dangling detection', () {
      final String orphanOld = VaultLayout.pageOriginal(_hx(1), _hx(1), 'jpg');
      final String tooYoung = VaultLayout.pageOriginal(_hx(1), _hx(2), 'jpg');
      final String trashedOrig = VaultLayout.pageOriginal(_hx(2), _hx(1), 'jpg');
      final String trashedProc = VaultLayout.pageProcessed(_hx(2), _hx(1), 'png');
      final String trashedThumb = VaultLayout.pageThumb(_hx(2), _hx(1));
      final String nonVaultExport = VaultLayout.exportPath('report.pdf');
      const String unknownFile = 'other_dir/file.jpg';
      final String danglingPath = VaultLayout.pageOriginal(_hx(3), _hx(1), 'jpg');

      final int t0 = 50000000000;
      final List<DiskFile> onDisk = <DiskFile>[
        DiskFile(relPath: orphanOld, sizeBytes: 100, modifiedAtMs: t0 - kDefaultOrphanGraceMs),
        DiskFile(relPath: tooYoung, sizeBytes: 100, modifiedAtMs: t0 - kDefaultOrphanGraceMs + 1),
        DiskFile(relPath: trashedOrig, sizeBytes: 100, modifiedAtMs: t0 - 99999999),
        DiskFile(relPath: trashedProc, sizeBytes: 100, modifiedAtMs: t0 - 99999999),
        DiskFile(relPath: trashedThumb, sizeBytes: 100, modifiedAtMs: t0 - 99999999),
        DiskFile(relPath: nonVaultExport, sizeBytes: 100, modifiedAtMs: t0 - 99999999),
        const DiskFile(relPath: unknownFile, sizeBytes: 100, modifiedAtMs: 0),
      ];
      final Set<String> referenced = <String>{
        trashedOrig,
        trashedProc,
        trashedThumb,
        danglingPath,
      };

      final List<DiskFile> orphans = computeOrphans(onDisk, referenced, t0);
      expect(orphans.map((DiskFile d) => d.relPath).toList(), <String>[orphanOld]);

      final List<String> dangling = findDangling(
        referenced,
        onDisk.map((DiskFile d) => d.relPath).toSet(),
      );
      expect(dangling, <String>[danglingPath]);
    });
  });

  group('Temp cleanup & clearCache', () {
    test('cleanStaleTemp enforces exact 24h boundary & counts failed deletes without throwing', () async {
      await dirs.ensureVaultInitialized();
      final File oldTmp = dirs.resolveVaultFile(VaultLayout.tempPath(_hx(1).substring(16)));
      final File youngTmp = dirs.resolveVaultFile(VaultLayout.tempPath(_hx(2).substring(16)));
      final File failTmp = dirs.resolveVaultFile(VaultLayout.tempPath(_hx(3).substring(16)));
      await oldTmp.parent.create(recursive: true);
      await oldTmp.writeAsBytes(<int>[1, 2]);
      await youngTmp.writeAsBytes(<int>[3, 4]);
      await failTmp.writeAsBytes(<int>[5, 6]);

      // Exact millisecond boundary tested cleanly without OS mtime truncation,
      // while deleting real temp files via RealFileOps.
      final DateTime now = DateTime.fromMillisecondsSinceEpoch(clockMs, isUtc: true);
      final _BoundaryFileOps ops = _BoundaryFileOps(
        failDeletePaths: <String>{failTmp.path},
        mtimeOverridesMs: <String, int>{
          oldTmp.path: clockMs - kDefaultStaleTempMaxAgeMs,
          youngTmp.path: clockMs - kDefaultStaleTempMaxAgeMs + 1,
          failTmp.path: clockMs - const Duration(hours: 30).inMilliseconds,
        },
      );
      final Vault tmpVault = Vault(
        directories: dirs,
        freeSpaceSource: const UnknownFreeSpace(),
        fileOps: ops,
        idGenerator: IdGenerator(Random(8)),
      );
      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: tmpVault,
        fileOps: ops,
        clockMs: () => clockMs,
      );

      final TempCleanupReport report = await maint.cleanStaleTemp(now: now);
      expect(report.deleted, 1);
      expect(report.failed, 1);
      expect(await oldTmp.exists(), isFalse);
      expect(await youngTmp.exists(), isTrue);
    });

    test('clearCache empties contents and preserves cache directory itself', () async {
      final File f1 = scope.file('cache/preview/a.jpg', createParents: true);
      final File f2 = scope.file('cache/b.tmp', createParents: true);
      await f1.writeAsBytes(Uint8List(300));
      await f2.writeAsBytes(Uint8List(200));

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        clockMs: () => clockMs,
      );
      final CacheClearReport res = await maint.clearCache();
      expect(res.succeeded, isTrue);
      expect(res.deletedBytes, 500);
      expect(res.deletedFiles, 2);
      expect(await dirs.cacheDir.exists(), isTrue);
      expect(await dirs.cacheDir.list().isEmpty, isTrue);
    });
  });

  group('Orphan sweeper safeguards & DB trash-trap integration', () {
    test('dryRun preserves orphans, delete preserves TRASHED DB files and reports dangling', () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
      addTearDown(db.close);
      final DocumentsDao docsDao = DocumentsDao(db, clockMs: () => clockMs);
      final TrashDao trashDao = TrashDao(db, clockMs: () => clockMs);

      final String docId = _hx(10);
      final String orig = VaultLayout.pageOriginal(docId, _hx(1), 'jpg');
      final String proc = VaultLayout.pageProcessed(docId, _hx(1), 'png');
      final String thumb = VaultLayout.pageThumb(docId, _hx(1));
      final String danglingRel = VaultLayout.pageOriginal(docId, _hx(2), 'jpg');
      final String orphanRel = VaultLayout.pageOriginal(_hx(99), _hx(1), 'jpg');

      await vault.writeBytes(orig, Uint8List(50));
      await vault.writeBytes(proc, Uint8List(60));
      await vault.writeBytes(thumb, Uint8List(30));
      await vault.writeBytes(orphanRel, Uint8List(77));

      // Age all on-disk files beyond 1h grace.
      final DateTime past = DateTime.fromMillisecondsSinceEpoch(
        clockMs - kDefaultOrphanGraceMs - 1000,
        isUtc: true,
      );
      for (final String rel in <String>[orig, proc, thumb, orphanRel]) {
        await dirs.resolveVaultFile(rel).setLastModified(past);
      }

      final DocumentRow doc = ((await docsDao.createWithPages(
        id: docId,
        title: 'Trashed Report',
        pages: <NewPageInput>[
          NewPageInput(
            originalRelPath: orig,
            processedRelPath: proc,
            thumbRelPath: thumb,
            sizeBytes: 50,
          ),
          NewPageInput(originalRelPath: danglingRel, sizeBytes: 10),
        ],
      )) as DbWriteOk<DocumentRow>).value;
      // Trash the document: its files MUST remain protected!
      await trashDao.softDeleteDocuments(<String>[doc.id], nowMs: clockMs);

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        referencedPathsSource: _MemReferencedPathsSource(
          await PagesDao(db).allReferencedRelPaths(),
        ),
        clockMs: () => clockMs,
      );

      final SweepReport dry = await maint.sweepOrphans(mode: SweepMode.dryRun);
      expect(dry.status, SweepStatus.completed);
      expect(dry.orphanCount, 1);
      expect(dry.orphanBytes, 77);
      expect(dry.deletedCount, 0);
      expect(dry.danglingCount, 1);
      expect(await vault.exists(orphanRel), isTrue);

      final SweepReport del = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(del.status, SweepStatus.completed);
      expect(del.deletedCount, 1);
      expect(del.deletedBytes, 77);
      expect(await vault.exists(orphanRel), isFalse);
      expect(await vault.exists(orig), isTrue);
      expect(await vault.exists(proc), isTrue);
      expect(await vault.exists(thumb), isTrue);
    });

    test('suspicious guard blocks delete when referenced empty & >= 20 files on disk', () async {
      for (int i = 0; i < 20; i++) {
        final String rel = VaultLayout.pageOriginal(_hx(50), _hx(i + 1), 'jpg');
        await vault.writeBytes(rel, Uint8List(10));
        await dirs.resolveVaultFile(rel).setLastModified(
          DateTime.fromMillisecondsSinceEpoch(clockMs - kDefaultOrphanGraceMs - 5000, isUtc: true),
        );
      }

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        referencedPathsSource: const EmptyReferencedPathsSource(),
        clockMs: () => clockMs,
      );

      final SweepReport report = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(report.status, SweepStatus.suspicious);
      expect(report.deletedCount, 0);
      expect((await vault.listAreaFiles(kVaultDocsDir)).length, 20);
    });

    test('200-file batch cap stops unless allowLarge=true', () async {
      final Set<String> ref = <String>{VaultLayout.pageOriginal(_hx(70), _hx(1), 'jpg')};
      await vault.writeBytes(ref.single, Uint8List(8));

      final DateTime oldTime = DateTime.fromMillisecondsSinceEpoch(
        clockMs - kDefaultOrphanGraceMs - 5000,
        isUtc: true,
      );
      for (int i = 0; i < 201; i++) {
        final String rel = VaultLayout.pageOriginal(_hx(71), _hx(i + 1), 'jpg');
        await vault.writeBytes(rel, Uint8List(8));
        await dirs.resolveVaultFile(rel).setLastModified(oldTime);
      }

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        referencedPathsSource: _MemReferencedPathsSource(ref),
        clockMs: () => clockMs,
      );

      final SweepReport capped = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(capped.status, SweepStatus.capped);
      expect(capped.deletedCount, 0);
      expect(capped.orphanCount, 201);

      final SweepReport allowed = await maint.sweepOrphans(
        mode: SweepMode.delete,
        allowLarge: true,
      );
      expect(allowed.status, SweepStatus.completed);
      expect(allowed.deletedCount, 201);
      expect(await vault.exists(ref.single), isTrue);
    });

    test('keeps file touched between listing and delete, and skips unknown dirs', () async {
      final String raceRel = VaultLayout.pageOriginal(_hx(80), _hx(1), 'jpg');
      await vault.writeBytes(raceRel, Uint8List(20));
      final File raceFile = dirs.resolveVaultFile(raceRel);
      await raceFile.setLastModified(
        DateTime.fromMillisecondsSinceEpoch(clockMs - kDefaultOrphanGraceMs - 1000, isUtc: true),
      );
      dirs.resolveVaultFile('docs/not_a_doc/random.txt')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('ignore me');

      bool touched = false;
      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        fileOps: _BoundaryFileOps(
          onBeforeStatOrphan: (File f) async {
            if (!touched && f.path == raceFile.path) {
              touched = true;
              await raceFile.setLastModified(
                DateTime.fromMillisecondsSinceEpoch(clockMs - 100, isUtc: true),
              );
            }
          },
        ),
        clockMs: () => clockMs,
      );

      final SweepReport rep = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(rep.skippedRaceCount, 1);
      expect(rep.deletedCount, 0);
      expect(await raceFile.exists(), isTrue);
      expect(dirs.resolveVaultFile('docs/not_a_doc/random.txt').existsSync(), isTrue);
    });

    test('skips symlinks cleanly without deleting symlink target', () async {
      final File outsideTarget = scope.file('outside/secret.txt', createParents: true);
      await outsideTarget.writeAsString('do not touch');
      await dirs.ensureVaultInitialized();
      final File linkFile = dirs.resolveVaultFile(
        VaultLayout.pageOriginal(_hx(85), _hx(1), 'jpg'),
      );
      await linkFile.parent.create(recursive: true);

      try {
        await Link(linkFile.path).create(outsideTarget.path);
      } on FileSystemException catch (e) {
        markTestSkipped('Symlink creation requires privileges on host: ${e.message}');
        return;
      }

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        clockMs: () => clockMs + kDefaultOrphanGraceMs + 10000,
      );
      final SweepReport res = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(res.deletedCount, 0);
      expect(await outsideTarget.readAsString(), 'do not touch');
    });

    test('preserves directory containing a referenced file when deleting same-folder orphan', () async {
      final String refRel = VaultLayout.pageOriginal(_hx(90), _hx(1), 'jpg');
      final String orphanRel = VaultLayout.pageOriginal(_hx(90), _hx(2), 'jpg');
      await vault.writeBytes(refRel, Uint8List(24));
      await vault.writeBytes(orphanRel, Uint8List(32));
      final DateTime aged = DateTime.fromMillisecondsSinceEpoch(
        clockMs - kDefaultOrphanGraceMs - 2000,
        isUtc: true,
      );
      await dirs.resolveVaultFile(refRel).setLastModified(aged);
      await dirs.resolveVaultFile(orphanRel).setLastModified(aged);

      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: vault,
        referencedPathsSource: _MemReferencedPathsSource(<String>{refRel}),
        clockMs: () => clockMs,
      );
      final SweepReport report = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(report.deletedCount, 1);
      expect(await vault.exists(orphanRel), isFalse);
      expect(await vault.exists(refRel), isTrue);
      expect(
        await dirs.resolveVaultDir(VaultLayout.documentDir(_hx(90))).exists(),
        isTrue,
      );
    });

    test('preserves real temp files younger than 1h and at 1h minus 1ms, deletes at 1h', () async {
      final String youngRel = VaultLayout.pageOriginal(_hx(91), _hx(1), 'jpg');
      final String minus1MsRel = VaultLayout.pageOriginal(_hx(91), _hx(2), 'jpg');
      final String exactBoundaryRel = VaultLayout.pageOriginal(_hx(91), _hx(3), 'jpg');
      final String refRel = VaultLayout.pageOriginal(_hx(92), _hx(1), 'jpg');

      await vault.writeBytes(youngRel, Uint8List(10));
      await vault.writeBytes(minus1MsRel, Uint8List(10));
      await vault.writeBytes(exactBoundaryRel, Uint8List(10));
      await vault.writeBytes(refRel, Uint8List(10));

      final _BoundaryFileOps ops = _BoundaryFileOps(
        mtimeOverridesMs: <String, int>{
          dirs.resolveVaultFile(youngRel).path: clockMs - 60000,
          dirs.resolveVaultFile(minus1MsRel).path: clockMs - kDefaultOrphanGraceMs + 1,
          dirs.resolveVaultFile(exactBoundaryRel).path: clockMs - kDefaultOrphanGraceMs,
        },
      );
      final Vault boundaryVault = Vault(
        directories: dirs,
        freeSpaceSource: const UnknownFreeSpace(),
        fileOps: ops,
        idGenerator: IdGenerator(Random(19)),
      );
      final VaultMaintenance maint = VaultMaintenance(
        directories: dirs,
        vault: boundaryVault,
        referencedPathsSource: _MemReferencedPathsSource(<String>{refRel}),
        fileOps: ops,
        clockMs: () => clockMs,
      );

      final SweepReport report = await maint.sweepOrphans(mode: SweepMode.delete);
      expect(report.deletedCount, 1);
      expect(await boundaryVault.exists(youngRel), isTrue);
      expect(await boundaryVault.exists(minus1MsRel), isTrue);
      expect(await boundaryVault.exists(exactBoundaryRel), isFalse);
    });
  });

  group('Startup stale temp cleanup scheduling', () {
    testWidgets('never schedules cleanup in demo/test scopes', (
      WidgetTester tester,
    ) async {
      final _CountingMaintenance counting = _CountingMaintenance(
        directories: dirs,
        vault: vault,
      );

      await tester.pumpWidget(
        buildDemoApp(
          overrides: [
            vaultMaintenanceProvider.overrideWith((Ref ref) async => counting),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 15));
      expect(counting.cleanCalls, 0);
    });

    testWidgets('schedules once after delay when enabled without blocking first frame', (
      WidgetTester tester,
    ) async {
      final _CountingMaintenance counting = _CountingMaintenance(
        directories: dirs,
        vault: vault,
      );

      await tester.pumpWidget(
        buildEmptyApp(
          overrides: [
            vaultMaintenanceProvider.overrideWith((Ref ref) async => counting),
            startupTempCleanupDelayProvider.overrideWithValue(
              const Duration(milliseconds: 50),
            ),
          ],
        ),
      );
      await tester.pump();
      expect(counting.cleanCalls, 0);
      await tester.pump(const Duration(milliseconds: 60));
      expect(counting.cleanCalls, 1);
    });
  });
}
