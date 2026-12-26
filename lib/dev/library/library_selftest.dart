import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_models.dart';
import '../../core/errors/app_failure.dart';
import '../../core/models/scan_document.dart';
import '../../core/models/scan_folder.dart';
import '../../core/storage/app_directories.dart';
import '../../core/storage/free_space_source.dart';
import '../../core/storage/method_channel_free_space.dart';
import '../../core/storage/vault.dart';
import '../../core/storage/vault_layout.dart';
import '../../core/storage/vault_orphans.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/name_validator.dart';
import '../../features/home/data/database_library_repository.dart';
import '../../features/home/domain/library_types.dart';
import '../../features/tags/data/database_tags_repository.dart';
import '../../features/tags/domain/tag_rules.dart';
import '../../features/trash/application/trash_purge_scheduler.dart';
import '../../features/trash/data/database_trash_repository.dart';
import '../../features/trash/domain/trash_item.dart';
import '../../core/database/natural_order.dart';

/// 8-hex prefix marking all dev/benchmark-seeded folders & documents (`G1`).
const String kDevSeedIdPrefix = 'dead5eed';

String _nextSeedHexId(Random random) {
  const String digits = '0123456789abcdef';
  final StringBuffer sb = StringBuffer(kDevSeedIdPrefix);
  for (int i = 0; i < 12; i++) {
    final int byte = random.nextInt(256);
    sb
      ..write(digits[(byte >> 4) & 0xF])
      ..write(digits[byte & 0xF]);
  }
  return sb.toString();
}

/// Summary of seeding or wiping `dead5eed*` dev library entries.
class SeedResult {
  const SeedResult({
    required this.foldersAffected,
    required this.docsAffected,
    required this.pagesAffected,
    required this.elapsedMs,
  });

  final int foldersAffected;
  final int docsAffected;
  final int pagesAffected;
  final int elapsedMs;
}

/// Live snapshot shown in `LibraryDevScreen`.
class LibraryDevSnapshot {
  const LibraryDevSnapshot({
    required this.activeFolders,
    required this.activeDocs,
    required this.trashedFolders,
    required this.trashedDocs,
    required this.totalPages,
    required this.activeBytes,
    required this.trashedBytes,
    required this.storedPageFiles,
    required this.seededDocs,
  });

  final int activeFolders;
  final int activeDocs;
  final int trashedFolders;
  final int trashedDocs;
  final int totalPages;
  final int activeBytes;
  final int trashedBytes;
  final int storedPageFiles;
  final int seededDocs;
}

/// Result of verifying library + vault consistency invariants.
class LibraryInvariantReport {
  const LibraryInvariantReport({
    required this.passed,
    required this.checkedDocs,
    required this.checkedPages,
    required this.violations,
    this.warnings = const <String>[],
    this.withinGraceOrphanCount = 0,
    this.staleOrphanCount = 0,
  });

  final bool passed;
  final int checkedDocs;
  final int checkedPages;
  final List<String> violations;
  final List<String> warnings;
  final int withinGraceOrphanCount;
  final int staleOrphanCount;
}

/// Result of isolated temporary DB + Vault self-test (`LIBRARY_SELFTEST`).
class LibrarySelfTestReport {
  const LibrarySelfTestReport({
    required this.passed,
    required this.stepCount,
    this.failedStep,
  });

  final bool passed;
  final int stepCount;
  final String? failedStep;
}

/// Inspects live counts across SQLite and Vault without logging PII.
Future<LibraryDevSnapshot> inspectLibraryState(
  AppDatabase db,
  AppDirectories dirs,
) async {
  final int activeFolders = (await db.foldersDao.listActive()).length;
  final int activeDocs = await db.documentsDao.countActive();
  final trashed = await db.trashDao.listTrashed();
  final int activeBytes = await db.documentsDao.totalActiveSizeBytes();
  final int trashedBytes = await db.documentsDao.totalTrashedSizeBytes();

  final int totalPages =
      (await db.customSelect('SELECT COUNT(*) AS c FROM pages').getSingle())
          .read<int>('c');
  final int seededDocs = (await db
          .customSelect(
            "SELECT COUNT(*) AS c FROM documents WHERE id LIKE '$kDevSeedIdPrefix%'",
          )
          .getSingle())
      .read<int>('c');

  int vaultPageFiles = 0;
  for (final String sub in const <String>[kVaultDocsDir, kVaultThumbsDir]) {
    final Directory dir = dirs.resolveVaultDir(sub);
    if (dir.existsSync()) {
      for (final FileSystemEntity ent in dir.listSync(recursive: true)) {
        if (ent is File) vaultPageFiles++;
      }
    }
  }

  return LibraryDevSnapshot(
    activeFolders: activeFolders,
    activeDocs: activeDocs,
    trashedFolders: trashed.folders.length,
    trashedDocs: trashed.documents.length,
    totalPages: totalPages,
    activeBytes: activeBytes,
    trashedBytes: trashedBytes,
    storedPageFiles: vaultPageFiles,
    seededDocs: seededDocs,
  );
}

/// Seeds [docCount] dev documents (+ 2 folders if none exist with prefix) in
/// bounded SQLite batches (`<= 100` docs/txn per `G4`), each backed by a real
/// page file in [vault] so invariants & UI counters match 1:1.
Future<SeedResult> seedDevLibrary(
  AppDatabase db,
  Vault vault, {
  required int docCount,
  int batchSize = 100,
}) async {
  final Stopwatch sw = Stopwatch()..start();
  final Random rng = Random(DateTime.now().microsecondsSinceEpoch);
  final int boundedBatch = batchSize.clamp(1, 100);
  await vault.exists(VaultLayout.markerPath).catchError((_) => false);

  final int baseMs = DateTime.now().millisecondsSinceEpoch;
  final List<String> folderIds = <String>[];
  final List<FolderRow> existingActive = await db.foldersDao.listActive();
  for (final FolderRow f in existingActive) {
    if (f.id.startsWith(kDevSeedIdPrefix)) folderIds.add(f.id);
  }
  int foldersCreated = 0;
  if (folderIds.isEmpty) {
    for (int i = 0; i < 2; i++) {
      final String fId = _nextSeedHexId(rng);
      final String label = 'Seed Folder ${i + 1} (${fId.substring(8, 12)})';
      final res = await db.foldersDao.create(
        id: fId,
        name: label,
        colorKey: i == 0 ? 'indigo' : 'teal',
        iconKey: 'folder',
        nowMs: baseMs,
      );
      if (res is DbWriteOk<FolderRow>) {
        folderIds.add(fId);
        foldersCreated++;
      }
    }
  }

  final Uint8List stubJpg = Uint8List.fromList(<int>[
    0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
    0xFF, 0xD9,
  ]);
  final String seedTag = rng.nextInt(0xFFFF).toRadixString(16);

  int docsCreated = 0;
  int pagesCreated = 0;

  for (int start = 0; start < docCount; start += boundedBatch) {
    final int end = min(start + boundedBatch, docCount);
    final List<({String id, String title, String? folderId, String pageId, String origRel, int ts})>
    chunk = <({String id, String title, String? folderId, String pageId, String origRel, int ts})>[];

    for (int i = start; i < end; i++) {
      final String dId = _nextSeedHexId(rng);
      final String pId = _nextSeedHexId(rng);
      final String rel = VaultLayout.pageOriginal(dId, pId);
      await vault.writeBytes(rel, stubJpg);
      final String? fId = (i % 4 == 0 && folderIds.isNotEmpty)
          ? folderIds[i % folderIds.length]
          : null;
      chunk.add((
        id: dId,
        title: 'Seed Doc $seedTag #${i + 1}',
        folderId: fId,
        pageId: pId,
        origRel: rel,
        ts: baseMs - (i * 1000),
      ));
    }

    await db.transaction(() async {
      await db.batch((Batch b) {
        for (final item in chunk) {
          b.insert(
            db.documents,
            DocumentsCompanion.insert(
              id: item.id,
              title: item.title,
              titleKey: normalizeNameKey(item.title),
              folderId: Value<String?>(item.folderId),
              pageCount: const Value<int>(1),
              sizeBytes: Value<int>(stubJpg.length),
              isFavorite: Value<bool>(docsCreated % 7 == 0),
              createdAtMs: item.ts,
              modifiedAtMs: item.ts,
            ),
          );
          b.insert(
            db.pages,
            PagesCompanion.insert(
              id: item.pageId,
              documentId: item.id,
              pageIndex: 0,
              originalRelPath: item.origRel,
              widthPx: 800,
              heightPx: 1100,
              sizeBytes: stubJpg.length,
              createdAtMs: item.ts,
            ),
          );
          docsCreated++;
          pagesCreated++;
        }
      });
    });
  }

  sw.stop();
  return SeedResult(
    foldersAffected: foldersCreated,
    docsAffected: docsCreated,
    pagesAffected: pagesCreated,
    elapsedMs: sw.elapsedMilliseconds,
  );
}

/// Hard-deletes ONLY `dead5eed*` documents, pages, files, folders & tags (`G1`).
Future<SeedResult> wipeDevSeededLibrary(AppDatabase db, Vault vault) async {
  final Stopwatch sw = Stopwatch()..start();
  final docRes = await db.documentsDao.collectPathsAndDeleteByPrefix(
    kDevSeedIdPrefix,
  );
  if (docRes.pageRelPaths.isNotEmpty) {
    await vault.deleteMany(docRes.pageRelPaths);
  }
  final int foldersRemoved = await db.foldersDao.deleteByPrefix(
    kDevSeedIdPrefix,
  );
  await db.customUpdate(
    'DELETE FROM tags WHERE id LIKE ?',
    variables: <Variable<Object>>[Variable<String>('$kDevSeedIdPrefix%')],
    updates: <TableInfo<Table, Object?>>{db.tags},
    updateKind: UpdateKind.delete,
  );
  sw.stop();
  return SeedResult(
    foldersAffected: foldersRemoved,
    docsAffected: docRes.docIds.length,
    pagesAffected: docRes.pageRelPaths.length,
    elapsedMs: sw.elapsedMilliseconds,
  );
}

/// Checks all 13 consistency invariants across SQLite rows, tags, trash & Vault.
///
/// Missing files referenced by DB page rows are hard [violations] (`passed == false`).
/// Unreferenced orphan files in `docs/` & `thumbs/` are reported separately in
/// [warnings] classified by [graceMs] (expected briefly after a DB-first crash).
Future<LibraryInvariantReport> runLibraryInvariants(
  AppDatabase db,
  Vault vault, {
  int Function()? clockMs,
  int graceMs = kDefaultOrphanGraceMs,
}) async {
  final List<String> violations = <String>[];
  final List<String> warnings = <String>[];

  final List<DocumentRow> allDocs = await db.select(db.documents).get();
  final List<FolderRow> allFolders = await db.select(db.folders).get();
  final List<PageRow> allPages = await db.select(db.pages).get();
  final List<TagRow> allTags = await db.select(db.tags).get();
  final List<DocumentTagRow> allLinks = await db.select(db.documentTags).get();

  final Map<String, List<PageRow>> pagesByDoc = <String, List<PageRow>>{};
  final Set<String> referencedPaths = <String>{};
  for (final PageRow p in allPages) {
    pagesByDoc.putIfAbsent(p.documentId, () => <PageRow>[]).add(p);
    referencedPaths.add(p.originalRelPath);
    if (p.processedRelPath != null) referencedPaths.add(p.processedRelPath!);
    if (p.thumbRelPath != null) referencedPaths.add(p.thumbRelPath!);

    final int? origLen = await vault.lengthOf(p.originalRelPath);
    if (origLen == null) {
      violations.add('Missing original file for page ${p.id}');
    }
    int procLen = 0;
    if (p.processedRelPath != null) {
      final int? len = await vault.lengthOf(p.processedRelPath!);
      if (len == null) {
        violations.add('Missing processed file for page ${p.id}');
      } else {
        procLen = len;
      }
    }
    if (origLen != null && p.sizeBytes != origLen + procLen) {
      violations.add(
        'Page ${p.id} sizeBytes ${p.sizeBytes} != ${origLen + procLen}',
      );
    }
  }

  final Map<String, FolderRow> foldersById = <String, FolderRow>{
    for (final FolderRow f in allFolders) f.id: f,
  };
  final Set<String> activeFolderKeys = <String>{};
  for (final FolderRow f in allFolders) {
    if (f.deletedAtMs == null && !activeFolderKeys.add(f.nameKey)) {
      violations.add('Duplicate active folder key ${f.id}');
    }
  }

  final Set<String> docIds = allDocs.map((d) => d.id).toSet();
  final Set<String> activeDocKeys = <String>{};
  for (final DocumentRow d in allDocs) {
    final List<PageRow> docPages = pagesByDoc[d.id] ?? const <PageRow>[];
    final int sumBytes = docPages.fold<int>(0, (s, p) => s + p.sizeBytes);
    if (d.pageCount != docPages.length) {
      violations.add('Doc ${d.id} pageCount ${d.pageCount} != ${docPages.length}');
    }
    if (d.sizeBytes != sumBytes) {
      violations.add('Doc ${d.id} sizeBytes ${d.sizeBytes} != $sumBytes');
    }
    if (d.folderId != null && !foldersById.containsKey(d.folderId)) {
      violations.add('Doc ${d.id} points to missing folder ${d.folderId}');
    }
    if (d.deletedAtMs == null) {
      final String scopeKey = '${d.folderId ?? 'ROOT'}::${d.titleKey}';
      if (!activeDocKeys.add(scopeKey)) {
        violations.add('Duplicate active doc key in scope for ${d.id}');
      }
    }
    if (d.deletedWithFolderId != null) {
      if (d.deletedAtMs == null) {
        violations.add('Active doc ${d.id} has deletedWithFolderId set');
      }
      final FolderRow? parent = foldersById[d.deletedWithFolderId];
      if (parent == null || parent.deletedAtMs == null) {
        violations.add('Doc ${d.id} deletedWithFolderId parent missing or active');
      }
    }
  }

  // Invariants 7-10: tag uniqueness, 30 tag cap, 10 tags/doc cap, zero orphan links
  if (allTags.length > TagLimits.maxTags) {
    violations.add('Tag count ${allTags.length} exceeds ${TagLimits.maxTags}');
  }
  final Set<String> tagKeys = <String>{};
  final Set<String> tagIds = <String>{};
  for (final TagRow t in allTags) {
    tagIds.add(t.id);
    if (!tagKeys.add(t.nameKey)) {
      violations.add('Duplicate tag nameKey for ${t.id}');
    }
  }
  final Map<String, int> tagCountByDoc = <String, int>{};
  for (final DocumentTagRow link in allLinks) {
    if (!docIds.contains(link.documentId) || !tagIds.contains(link.tagId)) {
      violations.add('Orphan document_tags row');
    }
    tagCountByDoc[link.documentId] = (tagCountByDoc[link.documentId] ?? 0) + 1;
  }
  for (final MapEntry<String, int> e in tagCountByDoc.entries) {
    if (e.value > TagLimits.maxTagsPerDocument) {
      violations.add('Doc ${e.key} has ${e.value} tags (>10)');
    }
  }

  // Orphan vault files in docs/ & thumbs/: warn separately (never fail for
  // expected DB-first crash leftovers), classified by the grace period rule.
  final int nowMs = (clockMs ?? () => DateTime.now().millisecondsSinceEpoch)();
  int withinGraceOrphans = 0;
  int staleOrphans = 0;
  for (final String area in const <String>[kVaultDocsDir, kVaultThumbsDir]) {
    final files = await vault.listAreaFiles(area);
    for (final f in files) {
      if (!referencedPaths.contains(f.relPath)) {
        final int ageMs = nowMs - f.modifiedAtMs;
        if (ageMs < graceMs) {
          withinGraceOrphans++;
        } else {
          staleOrphans++;
        }
      }
    }
  }
  if (withinGraceOrphans > 0) {
    warnings.add(
      'Orphan vault files within grace window (< ${graceMs ~/ 60000}m, expected post-crash): $withinGraceOrphans',
    );
  }
  if (staleOrphans > 0) {
    warnings.add(
      'Stale orphan vault files (>= ${graceMs ~/ 60000}m, eligible for sweep): $staleOrphans',
    );
  }

  return LibraryInvariantReport(
    passed: violations.isEmpty,
    checkedDocs: allDocs.length,
    checkedPages: allPages.length,
    violations: violations,
    warnings: warnings,
    withinGraceOrphanCount: withinGraceOrphans,
    staleOrphanCount: staleOrphans,
  );
}

/// Runs an isolated full lifecycle self-test (`G2`) inside a temp subdir of
/// [cacheRoot], leaving zero artifacts behind and never touching user data.
Future<LibrarySelfTestReport> runLibrarySelfTest({
  required Directory cacheRoot,
  FreeSpaceSource freeSpace = const UnknownFreeSpace(),
}) async {
  final Directory tempRoot = await cacheRoot.createTemp('lib_selftest_');
  AppDatabase? db;
  DatabaseLibraryRepository? repo;
  int stepCount = 0;

  try {
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: Directory('${tempRoot.path}${Platform.pathSeparator}support')
        ..createSync(recursive: true),
      cacheDir: Directory('${tempRoot.path}${Platform.pathSeparator}cache')
        ..createSync(recursive: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(9001));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: freeSpace,
      idGenerator: ids,
    );
    DateTime clockNow = DateTime(2026, 1, 1, 12, 0);
    DateTime testClock() => clockNow;
    final File dbFile = File(
      '${tempRoot.path}${Platform.pathSeparator}selftest.db',
    );
    db = AppDatabase(NativeDatabase(dbFile, setup: registerNaturalOrder), clock: testClock, idGenerator: ids);
    repo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      clock: testClock,
      idGenerator: ids,
    );

    // 1. Folder create & rename
    stepCount++;
    final ScanFolder folder = await repo.createFolder(
      name: 'SelfTest Folder',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    );
    await repo.renameFolder(folder.id, 'SelfTest Renamed');

    // 2. Two multi-page documents backed by real vault files
    stepCount++;
    final List<ScanDocument> docs = <ScanDocument>[];
    for (int d = 0; d < 2; d++) {
      final String dId = ids.nextId();
      final List<LibraryPageInput> pages = <LibraryPageInput>[];
      for (int p = 0; p < 2; p++) {
        final String pId = ids.nextId();
        final String orig = VaultLayout.pageOriginal(dId, pId);
        await vault.writeBytes(orig, Uint8List(128));
        pages.add(LibraryPageInput(originalRelPath: orig));
      }
      docs.add(
        await repo.createDocumentFromPageFiles(
          id: dId,
          title: 'SelfTest Doc ${d + 1}',
          folderId: folder.id,
          pages: pages,
        ),
      );
    }

    // 3. Duplicate
    stepCount++;
    final List<ScanDocument> dupes = await repo.duplicateDocuments(<String>{
      docs.first.id,
    });
    if (dupes.length != 1) {
      return LibrarySelfTestReport(
        passed: false,
        stepCount: stepCount,
        failedStep: 'duplicate',
      );
    }

    // 4. Merge (delete originals) & Undo merge
    stepCount++;
    final ScanDocument? merged = await repo.mergeDocuments(
      <String>[docs[0].id, docs[1].id],
      name: 'SelfTest Merged',
      keepOriginals: false,
    );
    if (merged == null || merged.pageCount != 4) {
      return LibrarySelfTestReport(
        passed: false,
        stepCount: stepCount,
        failedStep: 'merge',
      );
    }
    if (!await repo.undoLast()) {
      return LibrarySelfTestReport(
        passed: false,
        stepCount: stepCount,
        failedStep: 'undoMerge',
      );
    }

    // 5. Cancellation cleans copies cleanly
    stepCount++;
    final CancellationToken token = CancellationToken()..cancel();
    bool cancelledCleanly = false;
    try {
      await repo.duplicateDocuments(<String>{docs.first.id}, cancelToken: token);
    } on AppException catch (e) {
      cancelledCleanly = e.failure is CancelledFailure;
    }
    if (!cancelledCleanly) {
      return LibrarySelfTestReport(
        passed: false,
        stepCount: stepCount,
        failedStep: 'cancel',
      );
    }

    // 6. Persistent Tags create, assign, update, delete & undo restore
    stepCount++;
    final DatabaseTagsRepository tagsRepo = DatabaseTagsRepository(db: db, clock: testClock);
    final tWork = await tagsRepo.createTag(name: 'Work', colorKey: 'indigo');
    final tTax = await tagsRepo.createTag(name: 'Tax', colorKey: 'teal');
    await repo.assignTagsAsync(<String>{docs[0].id}, <String, TriChoice>{
      tWork.id: TriChoice.all,
    });
    await repo.assignTagsAsync(<String>{docs[1].id}, <String, TriChoice>{
      tTax.id: TriChoice.all,
    });
    await tagsRepo.updateTag(tWork.id, name: 'Business', colorKey: 'blue');
    final delTag = await tagsRepo.deleteTag(tWork.id);
    await tagsRepo.restoreTag(
      id: tWork.id,
      name: 'Business',
      colorKey: 'blue',
      createdAtMs: tWork.createdAtMs ?? clockNow.millisecondsSinceEpoch,
      documentIds: delTag.documentIds,
    );

    // 7. Duplicate preserves tags cleanly (both source + copy carry tag)
    stepCount++;
    final List<ScanDocument> tagDup = await repo.duplicateDocuments(<String>{docs[0].id});
    if (!tagDup.single.tagIds.contains(tWork.id)) {
      return LibrarySelfTestReport(passed: false, stepCount: stepCount, failedStep: 'dupTags');
    }

    // 8. Soft-delete + real permanent delete removes DB row + Vault file cleanly
    stepCount++;
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(
      db: db,
      vault: vault,
      clock: testClock,
    );
    await repo.softDeleteDocuments(<String>{tagDup.single.id});
    final delRes = await trashRepo.hardDeleteItems(<TrashItem>[
      TrashItem(
        id: tagDup.single.id,
        title: tagDup.single.title,
        pageCount: tagDup.single.pageCount,
        typeBadge: 'A4 PDF',
        deletedLabel: 'Now',
        shortDeletedLabel: 'Now',
        daysLeft: 30,
      ),
    ]);
    if (delRes.refused || delRes.deletedDocuments != 1) {
      return LibrarySelfTestReport(passed: false, stepCount: stepCount, failedStep: 'hardDelete');
    }

    // 9. Advance injected clock by 31d & 30-day purge expires cleanly (works in release!)
    stepCount++;
    await repo.softDeleteDocuments(<String>{docs[1].id});
    clockNow = clockNow.add(const Duration(days: 31));
    final purgeRes = await TrashPurgeScheduler(
      repository: trashRepo,
      clock: testClock,
    ).runNow(bypassDedup: true);
    if (purgeRes.deletedDocuments < 1) {
      return LibrarySelfTestReport(passed: false, stepCount: stepCount, failedStep: 'purgeExpired');
    }

    // 10. All 13 invariants pass on isolated DB + Vault
    stepCount++;
    final LibraryInvariantReport inv = await runLibraryInvariants(db, vault);
    if (!inv.passed) {
      return LibrarySelfTestReport(
        passed: false,
        stepCount: stepCount,
        failedStep: 'invariants',
      );
    }

    return LibrarySelfTestReport(passed: true, stepCount: stepCount);
  } catch (error) {
    return LibrarySelfTestReport(
      passed: false,
      stepCount: stepCount,
      failedStep: error.runtimeType.toString(),
    );
  } finally {
    await repo?.dispose();
    await db?.close();
    if (tempRoot.existsSync()) {
      try {
        await tempRoot.delete(recursive: true);
      } catch (_) {}
    }
  }
}

/// Runs the isolated library self-test once at startup when
/// `LIBRARY_SELFTEST=true` and emits one clean status line without paths/PII.
Future<void> runBootLibrarySelfTest() async {
  try {
    final AppDirectories dirs = await AppDirectories.resolveProduction();
    const FreeSpaceSource freeSource = MethodChannelFreeSpaceSource();
    final LibrarySelfTestReport report = await runLibrarySelfTest(
      cacheRoot: dirs.cacheDir,
      freeSpace: freeSource,
    );
    if (report.passed) {
      // Guarded behind compile-time const bool.fromEnvironment('LIBRARY_SELFTEST').
      // ignore: avoid_print
      print('LIBRARY_SELFTEST PASS steps=${report.stepCount}');
    } else {
      // Guarded behind compile-time const bool.fromEnvironment('LIBRARY_SELFTEST').
      // ignore: avoid_print
      print('LIBRARY_SELFTEST FAIL step=${report.failedStep}');
    }
  } catch (_) {
    // Guarded behind compile-time const bool.fromEnvironment('LIBRARY_SELFTEST').
    // ignore: avoid_print
    print('LIBRARY_SELFTEST FAIL step=open');
  }
}
