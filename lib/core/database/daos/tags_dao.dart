import 'package:drift/drift.dart';

import '../../utils/id_generator.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/tags_table.dart';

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

  /// Creates a globally unique tag row.
  Future<DbWriteResult<TagRow>> create({
    required String name,
    required String colorKey,
    int? nowMs,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a tag name');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Tag name too long');
    }
    final String key = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<TagRow>>(() async {
      final TagRow? clash = await (select(
        tags,
      )..where(($TagsTable t) => t.nameKey.equals(key))).getSingleOrNull();
      if (clash != null) return const DbWriteResult.duplicateName();

      final String id = _idGenerator.nextId();
      await into(tags).insert(
        TagsCompanion.insert(
          id: id,
          name: trimmed,
          nameKey: key,
          colorKey: colorKey,
          createdAtMs: ts,
        ),
      );
      final TagRow created = await (select(
        tags,
      )..where(($TagsTable t) => t.id.equals(id))).getSingle();
      return DbWriteResult.ok(created);
    });
  }

  /// Renames a tag while checking global uniqueness.
  Future<DbWriteResult<TagRow>> rename(String tagId, String newName) async {
    final String trimmed = newName.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a tag name');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Tag name too long');
    }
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
        ),
      );
      final TagRow updated = await (select(
        tags,
      )..where(($TagsTable t) => t.id.equals(tagId))).getSingle();
      return DbWriteResult.ok(updated);
    });
  }

  /// Updates [colorKey] for [tagId].
  Future<TagRow?> recolor(String tagId, String colorKey) async {
    final int changed = await (update(tags)
          ..where(($TagsTable t) => t.id.equals(tagId)))
        .write(TagsCompanion(colorKey: Value<String>(colorKey)));
    if (changed == 0) return null;
    return (select(
      tags,
    )..where(($TagsTable t) => t.id.equals(tagId))).getSingleOrNull();
  }

  /// Deletes [tagId] (`document_tags` rows cascade automatically).
  Future<int> deleteTag(String tagId) {
    return (delete(tags)..where(($TagsTable t) => t.id.equals(tagId))).go();
  }

  /// Lists all tags with active (non-trashed) document counts in one query.
  Future<List<TagWithCount>> listWithCounts() async {
    final Expression<int> activeCountExpr = documents.id.count();
    final JoinedSelectStatement<HasResultSet, dynamic> query =
        select(tags).join(<Join<HasResultSet, dynamic>>[
          leftOuterJoin(
            documentTags,
            documentTags.tagId.equalsExp(tags.id),
            useColumns: false,
          ),
          leftOuterJoin(
            documents,
            documents.id.equalsExp(documentTags.documentId) &
                documents.deletedAtMs.isNull(),
            useColumns: false,
          ),
        ])
          ..addColumns(<Expression<Object>>[activeCountExpr])
          ..groupBy(<Expression<Object>>[tags.id])
          ..orderBy(<OrderingTerm>[
            OrderingTerm.asc(tags.nameKey),
            OrderingTerm.asc(tags.id),
          ]);

    final List<TypedResult> rows = await query.get();
    return rows.map((TypedResult row) {
      final TagRow tag = row.readTable(tags);
      return TagWithCount(
        id: tag.id,
        name: tag.name,
        nameKey: tag.nameKey,
        colorKey: tag.colorKey,
        createdAtMs: tag.createdAtMs,
        activeDocumentCount: row.read(activeCountExpr) ?? 0,
      );
    }).toList();
  }

  /// Idempotently links [tagId] to all [documentIds].
  Future<void> assign(List<String> documentIds, String tagId) async {
    if (documentIds.isEmpty) return;
    await batch((Batch b) {
      b.insertAll(
        documentTags,
        documentIds
            .toSet()
            .map(
              (String docId) =>
                  DocumentTagsCompanion.insert(documentId: docId, tagId: tagId),
            )
            .toList(),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  /// Removes links between [documentIds] and [tagId].
  Future<int> unassign(List<String> documentIds, String tagId) {
    if (documentIds.isEmpty) return Future<int>.value(0);
    return (delete(documentTags)
          ..where(
            ($DocumentTagsTable t) =>
                t.tagId.equals(tagId) & t.documentId.isIn(documentIds),
          ))
        .go();
  }

  /// Atomically replaces all tag assignments for [documentId].
  Future<void> replaceTagsForDocument(
    String documentId,
    List<String> tagIds,
  ) async {
    await transaction<void>(() async {
      await (delete(
        documentTags,
      )..where(($DocumentTagsTable t) => t.documentId.equals(documentId))).go();
      if (tagIds.isEmpty) return;
      await batch((Batch b) {
        b.insertAll(
          documentTags,
          tagIds
              .toSet()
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
    });
  }

  /// Loads tag IDs for multiple [documentIds] in a single query.
  Future<Map<String, List<String>>> tagIdsForDocuments(
    List<String> documentIds,
  ) async {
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

  /// Returns all document IDs linked to [tagId].
  Future<List<String>> documentIdsForTag(String tagId) async {
    final List<DocumentTagRow> rows = await (select(
      documentTags,
    )..where(($DocumentTagsTable t) => t.tagId.equals(tagId))).get();
    return rows.map((DocumentTagRow r) => r.documentId).toList();
  }
}
