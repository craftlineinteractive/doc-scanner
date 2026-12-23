import 'dart:math';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/tags_dao_helper.dart';
import '../../core/database/daos/trash_dev_aging.dart';
import '../../core/storage/vault.dart';
import '../../core/utils/name_validator.dart';
import '../../features/home/data/database_library_repository.dart';
import '../../features/tags/domain/tag_rules.dart';
import '../../features/trash/application/trash_purge_scheduler.dart';
import '../../features/trash/data/database_trash_repository.dart';
import '../../features/trash/domain/purge_policy.dart';
import '../../features/trash/domain/trash_item.dart';
import '../../features/trash/domain/trash_repository.dart';
import 'library_selftest.dart';

/// Seeds [docCount] tagged `dead5eed*` documents + up to [tagCount] `dead5eed*`
/// tags (keeping existing user tags untouched and total tags <= 30).
Future<({int docsCreated, int tagsCreated, int elapsedMs})>
seedTaggedDevDocuments(
  AppDatabase db,
  Vault vault, {
  int docCount = 20,
  int tagCount = 6,
}) async {
  final Stopwatch sw = Stopwatch()..start();
  final Random rng = Random(DateTime.now().microsecondsSinceEpoch);
  final List<String> colorKeys = <String>[
    'indigo',
    'teal',
    'amber',
    'rose',
    'emerald',
    'blue',
  ];

  final SeedResult seeded = await seedDevLibrary(db, vault, docCount: docCount);
  final List<TagRow> existing = await db.tagsDao.watchAllTags().first;
  final List<String> tagIds = existing
      .where((TagRow t) => t.id.startsWith(kDevSeedIdPrefix))
      .map((TagRow t) => t.id)
      .toList();

  int createdTags = 0;
  int suffix = 1;
  while (tagIds.length < tagCount && (existing.length + createdTags) < TagLimits.maxTags) {
    final String name = 'Seed Tag ${suffix.toString().padLeft(2, '0')}';
    final String id = '$kDevSeedIdPrefix${rng.nextInt(0x7fffffff).toRadixString(16).padLeft(8, '0')}'
        .padRight(32, 'a')
        .substring(0, 32);
    final TagWriteResult<TagRow> res = await db.tagsDao.createWithLimit(
      id: id,
      name: name,
      colorKey: colorKeys[createdTags % colorKeys.length],
    );
    suffix++;
    if (res is TagWriteOk<TagRow>) {
      tagIds.add(res.value.id);
      createdTags++;
    } else if (res is TagWriteLimitReached<TagRow>) {
      break;
    }
  }

  if (tagIds.isNotEmpty) {
    final List<DocumentRow> seededDocs = await (db.select(db.documents)
          ..where((t) => t.id.like('$kDevSeedIdPrefix%') & t.deletedAtMs.isNull())
          ..orderBy(<OrderingTerm Function($DocumentsTable)>[
            (t) => OrderingTerm.desc(t.createdAtMs),
          ])
          ..limit(docCount))
        .get();
    final Map<String, DocTagDelta> changes = <String, DocTagDelta>{};
    for (int i = 0; i < seededDocs.length; i++) {
      final Set<String> chosen = <String>{
        tagIds[i % tagIds.length],
        if (tagIds.length > 1 && i % 2 == 0) tagIds[(i + 1) % tagIds.length],
      };
      changes[seededDocs[i].id] = (addTagIds: chosen, removeTagIds: const <String>{});
    }
    if (changes.isNotEmpty) {
      await db.tagsDao.applyChoicesWithLimit(changes);
    }
  }

  sw.stop();
  return (
    docsCreated: seeded.docsAffected,
    tagsCreated: createdTags,
    elapsedMs: sw.elapsedMilliseconds,
  );
}

/// Moves all active `dead5eed*` documents into Trash.
Future<int> trashAllSeededDocuments(AppDatabase db) async {
  final List<DocumentRow> activeSeeded = await (db.select(
    db.documents,
  )..where((t) => t.id.like('$kDevSeedIdPrefix%') & t.deletedAtMs.isNull())).get();
  if (activeSeeded.isEmpty) return 0;
  return db.trashDao.softDeleteDocuments(
    activeSeeded.map((DocumentRow d) => d.id).toList(),
  );
}

/// Ages all trashed rows backwards by [days] (disabled in release builds).
Future<int> ageAllTrashDays(AppDatabase db, {required int days}) =>
    DevTrashAging.ageTrashForDev(db, days: days);

/// Executes an immediate 30-day purge run (bypassing the 60s dedup window).
Future<TrashPurgeResult> runPurgeNowDev(
  AppDatabase db,
  Vault vault, {
  DateTime? now,
}) {
  final DatabaseTrashRepository repo = DatabaseTrashRepository(
    db: db,
    vault: vault,
    clock: () => now ?? DateTime.now(),
  );
  return TrashPurgeScheduler(
    repository: repo,
    clock: () => now ?? DateTime.now(),
  ).runNow(bypassDedup: true);
}

/// Returns how many trashed documents are currently eligible for purge and
/// whether the backward-clock guard would block a purge run.
Future<({int eligibleCount, bool clockBehind})> purgeDryRunDev(
  AppDatabase db, {
  DateTime? now,
}) async {
  final int nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final int maxKnown = await db.trashDao.maxKnownTimestampMs();
  final int count = await db.trashDao.countExpired(nowMs);
  return (
    eligibleCount: count,
    clockBehind: TrashPurgePolicy.isClockBehind(
      nowMs: nowMs,
      maxKnownTimestampMs: maxKnown,
    ),
  );
}

/// Permanently deletes up to [count] trashed `dead5eed*` documents with a
/// 1.2s/file pause so kill-mid-delete testing can be triggered reliably.
Future<TrashDeleteResult> slowPermanentDeleteSeededDocs(
  AppDatabase db,
  Vault vault, {
  int count = 3,
}) async {
  final trashed = await db.trashDao.listTrashed();
  final List<TrashItem> targets = trashed.documents
      .where((DocumentRow d) => d.id.startsWith(kDevSeedIdPrefix))
      .take(count)
      .map(
        (DocumentRow d) => TrashItem(
          id: d.id,
          title: d.title,
          pageCount: d.pageCount,
          typeBadge: 'A4 PDF',
          deletedLabel: 'Deleted',
          shortDeletedLabel: 'Now',
          daysLeft: 30,
        ),
      )
      .toList();
  if (targets.isEmpty) return const TrashDeleteResult.ok();
  final DatabaseTrashRepository slowRepo = DatabaseTrashRepository(
    db: db,
    vault: vault,
    perFileDelayReader: () => const Duration(milliseconds: 1200),
  );
  return slowRepo.hardDeleteItems(targets);
}

/// Ensures dev-only unused imports don't creep; keeps `LibraryPageInput` helper
/// usable if needed.
String debugNormalizeName(String v) => normalizeNameKey(v);

Future<void> devAssignSampleTag(
  DatabaseLibraryRepository repo,
  String docId,
  String tagId,
) => repo.assignTagsAsync(<String>{docId}, <String, TriChoice>{
  tagId: TriChoice.all,
});
