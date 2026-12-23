import 'package:drift/drift.dart';

import '../../storage/vault_layout.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import 'tags_dao_helper.dart';

/// Transactional write helpers backing `TagsDao` limit-checked operations.
Future<TagWriteResult<TagRow>> restoreTagInTx(
  AppDatabase db, {
  required String id,
  required String name,
  required String colorKey,
  required int createdAtMs,
  required List<String> documentIds,
  required int maxTags,
  required int maxPerDocument,
}) async {
  if (!VaultLayout.isValidHexId(id)) {
    return const TagWriteResult.invalidInput('Invalid tag id');
  }
  final String? err = validateTagNameInput(name);
  if (err != null) return TagWriteResult.invalidInput(err);
  final String trimmed = name.trim();
  final String key = normalizeNameKey(trimmed);

  return db.transaction<TagWriteResult<TagRow>>(() async {
    final TagRow? idClash = await (db.select(
      db.tags,
    )..where(($TagsTable t) => t.id.equals(id))).getSingleOrNull();
    if (idClash != null) return const TagWriteResult.duplicateName();

    final TagRow? nameClash = await (db.select(
      db.tags,
    )..where(($TagsTable t) => t.nameKey.equals(key))).getSingleOrNull();
    if (nameClash != null) return const TagWriteResult.duplicateName();

    final Expression<int> cntExpr = db.tags.id.count();
    final int currentTotal =
        (await (db.selectOnly(db.tags)..addColumns(<Expression<Object>>[cntExpr]))
                .getSingle())
            .read(cntExpr) ??
        0;
    if (currentTotal >= maxTags) return const TagWriteResult.limitReached();

    await db.into(db.tags).insert(
      TagsCompanion.insert(
        id: id,
        name: trimmed,
        nameKey: key,
        colorKey: colorKey,
        createdAtMs: createdAtMs,
      ),
    );

    if (documentIds.isNotEmpty) {
      final Set<String> docSet = documentIds.toSet();
      final List<DocumentRow> existingDocs = await (db.select(
        db.documents,
      )..where(($DocumentsTable d) => d.id.isIn(docSet))).get();
      final Set<String> survivingIds = existingDocs.map((d) => d.id).toSet();

      if (survivingIds.isNotEmpty) {
        final List<DocumentTagRow> existingLinks = await (db.select(
          db.documentTags,
        )..where(($DocumentTagsTable dt) => dt.documentId.isIn(survivingIds))).get();
        final Map<String, int> countsByDoc = <String, int>{};
        for (final DocumentTagRow link in existingLinks) {
          countsByDoc[link.documentId] = (countsByDoc[link.documentId] ?? 0) + 1;
        }
        final List<DocumentTagsCompanion> toInsert = <DocumentTagsCompanion>[
          for (final String docId in survivingIds)
            if ((countsByDoc[docId] ?? 0) < maxPerDocument)
              DocumentTagsCompanion.insert(documentId: docId, tagId: id),
        ];
        if (toInsert.isNotEmpty) {
          await db.batch((Batch b) {
            b.insertAll(db.documentTags, toInsert, mode: InsertMode.insertOrIgnore);
          });
        }
      }
    }

    final TagRow restored = await (db.select(
      db.tags,
    )..where(($TagsTable t) => t.id.equals(id))).getSingle();
    return TagWriteResult.ok(restored);
  });
}

/// Atomically applies additions and removals per document enforcing [maxPerDocument].
Future<TagAssignOutcome> applyChoicesInTx(
  AppDatabase db,
  Map<String, DocTagDelta> changesByDoc, {
  required int maxPerDocument,
}) async {
  if (changesByDoc.isEmpty) {
    return const TagAssignOutcome.ok(<String, Set<String>>{});
  }
  final Set<String> allAddTagIds = <String>{
    for (final DocTagDelta d in changesByDoc.values) ...d.addTagIds,
  };
  return db.transaction<TagAssignOutcome>(() async {
    if (allAddTagIds.isNotEmpty) {
      final List<TagRow> foundTags = await (db.select(
        db.tags,
      )..where(($TagsTable t) => t.id.isIn(allAddTagIds))).get();
      if (foundTags.length != allAddTagIds.length) {
        return const TagAssignOutcome.notFound();
      }
    }

    final Set<String> docIds = changesByDoc.keys.toSet();
    final List<DocumentRow> foundDocs = await (db.select(
      db.documents,
    )..where(($DocumentsTable d) => d.id.isIn(docIds))).get();
    final Set<String> liveDocIds = foundDocs.map((d) => d.id).toSet();

    final List<DocumentTagRow> existing = await (db.select(
      db.documentTags,
    )..where(($DocumentTagsTable t) => t.documentId.isIn(liveDocIds))).get();
    final Map<String, Set<String>> currentByDoc = <String, Set<String>>{
      for (final String id in liveDocIds) id: <String>{},
    };
    for (final DocumentTagRow row in existing) {
      currentByDoc.putIfAbsent(row.documentId, () => <String>{}).add(row.tagId);
    }

    final List<String> offending = <String>[];
    final Map<String, Set<String>> nextByDoc = <String, Set<String>>{};
    for (final String docId in liveDocIds) {
      final DocTagDelta delta = changesByDoc[docId]!;
      final Set<String> prev = currentByDoc[docId] ?? const <String>{};
      final Set<String> next = Set<String>.from(prev)
        ..removeAll(delta.removeTagIds)
        ..addAll(delta.addTagIds);
      if (next.length > maxPerDocument) {
        offending.add(docId);
      } else {
        nextByDoc[docId] = next;
      }
    }
    if (offending.isNotEmpty) return TagAssignOutcome.limitExceeded(offending);

    for (final String docId in liveDocIds) {
      final Set<String> prev = currentByDoc[docId] ?? const <String>{};
      final Set<String> next = nextByDoc[docId]!;
      final Set<String> toRemove = prev.difference(next);
      final Set<String> toAdd = next.difference(prev);
      if (toRemove.isNotEmpty) {
        await (db.delete(db.documentTags)
              ..where(
                ($DocumentTagsTable t) =>
                    t.documentId.equals(docId) & t.tagId.isIn(toRemove),
              ))
            .go();
      }
      if (toAdd.isNotEmpty) {
        await db.batch((Batch b) {
          b.insertAll(
            db.documentTags,
            toAdd
                .map(
                  (String tid) => DocumentTagsCompanion.insert(
                    documentId: docId,
                    tagId: tid,
                  ),
                )
                .toList(),
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
    }
    return TagAssignOutcome.ok(currentByDoc);
  });
}

/// Atomically replaces all tag assignments for [documentId] enforcing [maxPerDocument].
Future<TagAssignOutcome> replaceTagsInTx(
  AppDatabase db,
  String documentId,
  List<String> tagIds, {
  required int maxPerDocument,
}) async {
  final Set<String> desired = tagIds.toSet();
  if (desired.length > maxPerDocument) {
    return TagAssignOutcome.limitExceeded(<String>[documentId]);
  }
  return db.transaction<TagAssignOutcome>(() async {
    final DocumentRow? doc = await (db.select(
      db.documents,
    )..where(($DocumentsTable d) => d.id.equals(documentId))).getSingleOrNull();
    if (doc == null) return const TagAssignOutcome.notFound();
    if (desired.isNotEmpty) {
      final List<TagRow> foundTags = await (db.select(
        db.tags,
      )..where(($TagsTable t) => t.id.isIn(desired))).get();
      if (foundTags.length != desired.length) {
        return const TagAssignOutcome.notFound();
      }
    }
    final List<DocumentTagRow> existing = await (db.select(
      db.documentTags,
    )..where(($DocumentTagsTable t) => t.documentId.equals(documentId))).get();
    final Set<String> previous = existing.map((e) => e.tagId).toSet();

    await (db.delete(
      db.documentTags,
    )..where(($DocumentTagsTable t) => t.documentId.equals(documentId))).go();
    if (desired.isNotEmpty) {
      await db.batch((Batch b) {
        b.insertAll(
          db.documentTags,
          desired
              .map(
                (String tid) => DocumentTagsCompanion.insert(
                  documentId: documentId,
                  tagId: tid,
                ),
              )
              .toList(),
          mode: InsertMode.insertOrIgnore,
        );
      });
    }
    return TagAssignOutcome.ok(<String, Set<String>>{documentId: previous});
  });
}
