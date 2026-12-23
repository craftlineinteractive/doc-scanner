import 'package:drift/drift.dart';

import '../../storage/vault_layout.dart';
import '../../utils/id_generator.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/tags_table.dart';
import 'tags_dao_helper.dart';
import 'tags_tx_helpers.dart';

part 'tags_dao.g.dart';

/// Transactional data access for tag CRUD, assignment & active tag counts.
@DriftAccessor(tables: <Type>[Tags, DocumentTags, Documents])
class TagsDao extends DatabaseAccessor<AppDatabase> with _$TagsDaoMixin {
  TagsDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
    IdGenerator? idGenerator,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs,
       _idGenerator = idGenerator ?? attachedDatabase.idGenerator;

  final ClockMs _clockMs;
  final IdGenerator _idGenerator;

  Stream<List<TagRow>> watchAllTags() =>
      (select(tags)..orderBy(<OrderingTerm Function($TagsTable)>[
            ($TagsTable t) => OrderingTerm.asc(t.createdAtMs),
            ($TagsTable t) => OrderingTerm.asc(t.id),
          ]))
          .watch();

  Stream<List<TagLinkPair>> watchAllLinks() =>
      (select(documentTags)..orderBy(<OrderingTerm Function($DocumentTagsTable)>[
            ($DocumentTagsTable t) => OrderingTerm.asc(t.documentId),
            ($DocumentTagsTable t) => OrderingTerm.asc(t.tagId),
          ]))
          .watch()
          .map(
            (List<DocumentTagRow> rows) => rows
                .map((r) => (documentId: r.documentId, tagId: r.tagId))
                .toList(),
          );

  Future<int> countTags() async {
    final Expression<int> cnt = tags.id.count();
    final TypedResult row = await (selectOnly(
      tags,
    )..addColumns(<Expression<Object>>[cnt])).getSingle();
    return row.read(cnt) ?? 0;
  }

  Future<DbWriteResult<TagRow>> create({
    required String name,
    required String colorKey,
    int? nowMs,
  }) async {
    final TagWriteResult<TagRow> res = await createWithLimit(
      name: name,
      colorKey: colorKey,
      maxTags: 1 << 20,
      nowMs: nowMs,
    );
    return switch (res) {
      TagWriteOk<TagRow>(:final value) => DbWriteResult.ok(value),
      TagWriteDuplicateName<TagRow>() => const DbWriteResult.duplicateName(),
      TagWriteInvalid<TagRow>(:final reason) => DbWriteResult.invalidInput(reason),
      _ => const DbWriteResult.invalidInput('Tag limit reached'),
    };
  }

  Future<TagWriteResult<TagRow>> createWithLimit({
    String? id,
    required String name,
    required String colorKey,
    int maxTags = 30,
    int? nowMs,
  }) async {
    if (id != null && !VaultLayout.isValidHexId(id)) {
      return const TagWriteResult.invalidInput('Invalid tag id');
    }
    final String? err = validateTagNameInput(name, strictLength: maxTags <= 30);
    if (err != null) return TagWriteResult.invalidInput(err);
    final String trimmed = name.trim();
    final String key = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<TagWriteResult<TagRow>>(() async {
      if (await countTags() >= maxTags) return const TagWriteResult.limitReached();
      final TagRow? clash = await (select(
        tags,
      )..where(($TagsTable t) => t.nameKey.equals(key))).getSingleOrNull();
      if (clash != null) return const TagWriteResult.duplicateName();

      final String tagId = id ?? _idGenerator.nextId();
      if (await (select(
            tags,
          )..where(($TagsTable t) => t.id.equals(tagId))).getSingleOrNull() !=
          null) {
        return const TagWriteResult.duplicateName();
      }
      await into(tags).insert(
        TagsCompanion.insert(
          id: tagId,
          name: trimmed,
          nameKey: key,
          colorKey: colorKey,
          createdAtMs: ts,
        ),
      );
      final TagRow created = await (select(
        tags,
      )..where(($TagsTable t) => t.id.equals(tagId))).getSingle();
      return TagWriteResult.ok(created);
    });
  }

  Future<TagWriteResult<TagRow>> restoreTag({
    required String id,
    required String name,
    required String colorKey,
    required int createdAtMs,
    required List<String> documentIds,
    int maxTags = 30,
    int maxPerDocument = 10,
  }) => restoreTagInTx(
    attachedDatabase,
    id: id,
    name: name,
    colorKey: colorKey,
    createdAtMs: createdAtMs,
    documentIds: documentIds,
    maxTags: maxTags,
    maxPerDocument: maxPerDocument,
  );

  Future<DbWriteResult<TagRow>> rename(String tagId, String newName) =>
      _updateFields(tagId, name: newName, strictLength: false);

  Future<TagRow?> recolor(String tagId, String colorKey) async {
    final int changed = await (update(tags)
          ..where(($TagsTable t) => t.id.equals(tagId)))
        .write(TagsCompanion(colorKey: Value<String>(colorKey)));
    if (changed == 0) return null;
    return (select(
      tags,
    )..where(($TagsTable t) => t.id.equals(tagId))).getSingleOrNull();
  }

  Future<DbWriteResult<TagRow>> updateTag(
    String tagId, {
    required String name,
    required String colorKey,
  }) => _updateFields(tagId, name: name, colorKey: colorKey);

  Future<DbWriteResult<TagRow>> _updateFields(
    String tagId, {
    required String name,
    String? colorKey,
    bool strictLength = true,
  }) async {
    final String? err = validateTagNameInput(name, strictLength: strictLength);
    if (err != null) return DbWriteResult.invalidInput(err);
    final String trimmed = name.trim();
    final String newKey = normalizeNameKey(trimmed);

    return transaction<DbWriteResult<TagRow>>(() async {
      final TagRow? existing = await (select(
        tags,
      )..where(($TagsTable t) => t.id.equals(tagId))).getSingleOrNull();
      if (existing == null) return const DbWriteResult.notFound();
      if (newKey != existing.nameKey) {
        final TagRow? clash = await (select(tags)
              ..where(
                ($TagsTable t) =>
                    t.nameKey.equals(newKey) & t.id.equals(tagId).not(),
              ))
            .getSingleOrNull();
        if (clash != null) return const DbWriteResult.duplicateName();
      }
      await (update(tags)..where(($TagsTable t) => t.id.equals(tagId))).write(
        TagsCompanion(
          name: Value<String>(trimmed),
          nameKey: Value<String>(newKey),
          colorKey: colorKey != null ? Value<String>(colorKey) : const Value.absent(),
        ),
      );
      final TagRow updated = await (select(
        tags,
      )..where(($TagsTable t) => t.id.equals(tagId))).getSingle();
      return DbWriteResult.ok(updated);
    });
  }

  Future<int> deleteTag(String tagId) =>
      (delete(tags)..where(($TagsTable t) => t.id.equals(tagId))).go();

  Future<({int deletedCount, List<String> documentIds})> deleteTagReturningDocs(
    String tagId,
  ) => transaction(() async {
    final List<String> linked = await documentIdsForTag(tagId);
    final int deleted = await (delete(
      tags,
    )..where(($TagsTable t) => t.id.equals(tagId))).go();
    return (deletedCount: deleted, documentIds: linked);
  });

  Future<List<TagWithCount>> listWithCounts() async =>
      mapTagsWithCounts(attachedDatabase, await buildTagsWithCountsQuery(attachedDatabase).get());

  Stream<List<TagWithCount>> watchListWithCounts() =>
      buildTagsWithCountsQuery(attachedDatabase).watch().map((rows) => mapTagsWithCounts(attachedDatabase, rows));

  Future<void> assign(List<String> documentIds, String tagId) async {
    if (documentIds.isEmpty) return;
    await batch((Batch b) {
      b.insertAll(
        documentTags,
        documentIds
            .toSet()
            .map((id) => DocumentTagsCompanion.insert(documentId: id, tagId: tagId))
            .toList(),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  Future<TagAssignOutcome> assignWithLimit(
    List<String> documentIds,
    String tagId, {
    int maxPerDocument = 10,
  }) => applyChoicesWithLimit(
    <String, DocTagDelta>{
      for (final String id in documentIds)
        id: (addTagIds: <String>{tagId}, removeTagIds: const <String>{}),
    },
    maxPerDocument: maxPerDocument,
  );

  Future<TagAssignOutcome> applyChoicesWithLimit(
    Map<String, DocTagDelta> changesByDoc, {
    int maxPerDocument = 10,
  }) => applyChoicesInTx(attachedDatabase, changesByDoc, maxPerDocument: maxPerDocument);

  Future<int> unassign(List<String> documentIds, String tagId) => documentIds.isEmpty
      ? Future<int>.value(0)
      : (delete(documentTags)
            ..where(($DocumentTagsTable t) =>
                t.tagId.equals(tagId) & t.documentId.isIn(documentIds)))
          .go();

  Future<void> replaceTagsForDocument(String documentId, List<String> tagIds) async {
    await transaction<void>(() async {
      await (delete(documentTags)..where(($DocumentTagsTable t) => t.documentId.equals(documentId))).go();
      if (tagIds.isEmpty) return;
      await batch((Batch b) {
        b.insertAll(
          documentTags,
          tagIds.toSet().map((tid) => DocumentTagsCompanion.insert(documentId: documentId, tagId: tid)).toList(),
          mode: InsertMode.insertOrIgnore,
        );
      });
    });
  }

  Future<TagAssignOutcome> replaceTagsForDocumentWithLimit(
    String documentId,
    List<String> tagIds, {
    int maxPerDocument = 10,
  }) => replaceTagsInTx(attachedDatabase, documentId, tagIds, maxPerDocument: maxPerDocument);

  Future<Map<String, List<String>>> tagIdsForDocuments(List<String> documentIds) async {
    if (documentIds.isEmpty) return <String, List<String>>{};
    final List<DocumentTagRow> rows = await (select(documentTags)
          ..where(($DocumentTagsTable t) => t.documentId.isIn(documentIds)))
        .get();
    final Map<String, List<String>> map = <String, List<String>>{};
    for (final DocumentTagRow row in rows) {
      map.putIfAbsent(row.documentId, () => <String>[]).add(row.tagId);
    }
    return map;
  }

  Future<List<String>> documentIdsForTag(String tagId) async =>
      (await (select(documentTags)..where(($DocumentTagsTable t) => t.tagId.equals(tagId))).get())
          .map((r) => r.documentId)
          .toList();
}
