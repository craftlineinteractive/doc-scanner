import 'package:drift/drift.dart';

import '../app_database.dart';
import '../database_models.dart';

/// Shared link tuple emitted by `TagsDao.watchAllLinks`.
typedef TagLinkPair = ({String documentId, String tagId});

/// Per-document tag delta passed to `TagsDao.applyChoicesWithLimit`.
typedef DocTagDelta = ({Set<String> addTagIds, Set<String> removeTagIds});

/// Typed outcome for limit- and uniqueness-checked tag writes (`create`, `restore`).
sealed class TagWriteResult<T> {
  const TagWriteResult();

  const factory TagWriteResult.ok(T value) = TagWriteOk<T>;
  const factory TagWriteResult.duplicateName() = TagWriteDuplicateName<T>;
  const factory TagWriteResult.limitReached() = TagWriteLimitReached<T>;
  const factory TagWriteResult.notFound() = TagWriteNotFound<T>;
  const factory TagWriteResult.invalidInput(String reason) = TagWriteInvalid<T>;
}

final class TagWriteOk<T> extends TagWriteResult<T> {
  const TagWriteOk(this.value);
  final T value;
}

final class TagWriteDuplicateName<T> extends TagWriteResult<T> {
  const TagWriteDuplicateName();
}

final class TagWriteLimitReached<T> extends TagWriteResult<T> {
  const TagWriteLimitReached();
}

final class TagWriteNotFound<T> extends TagWriteResult<T> {
  const TagWriteNotFound();
}

final class TagWriteInvalid<T> extends TagWriteResult<T> {
  const TagWriteInvalid(this.reason);
  final String reason;
}

/// Typed outcome for limit-checked document tag assignments (`maxTagsPerDocument`).
sealed class TagAssignOutcome {
  const TagAssignOutcome();

  const factory TagAssignOutcome.ok(
    Map<String, Set<String>> previousTagIdsByDocId,
  ) = TagAssignOk;
  const factory TagAssignOutcome.notFound() = TagAssignNotFound;
  const factory TagAssignOutcome.limitExceeded(List<String> offendingDocIds) =
      TagAssignLimitExceeded;
}

final class TagAssignOk extends TagAssignOutcome {
  const TagAssignOk(this.previousTagIdsByDocId);
  final Map<String, Set<String>> previousTagIdsByDocId;
}

final class TagAssignNotFound extends TagAssignOutcome {
  const TagAssignNotFound();
}

final class TagAssignLimitExceeded extends TagAssignOutcome {
  const TagAssignLimitExceeded(this.offendingDocIds);
  final List<String> offendingDocIds;
}

final RegExp _forbiddenChars = RegExp(r'[#,;/\\\x00-\x1F\x7F]');

/// Mirrors `validateTagName` rules inside the database boundary without
/// importing feature code into `lib/core/database/`.
String? validateTagNameInput(String rawName, {bool strictLength = true}) {
  final String trimmed = rawName.trim();
  if (trimmed.isEmpty) return 'Enter a tag name';
  if (strictLength && trimmed.length > 24) {
    return 'Tag name is too long (max 24 characters)';
  }
  if (!strictLength && trimmed.length > kMaxDatabaseNameLength) {
    return 'Tag name too long';
  }
  if (_forbiddenChars.hasMatch(trimmed)) {
    return "Tag name can't contain # , ; / \\";
  }
  return null;
}

/// Builds the tag-with-active-document-count query used by `TagsDao`.
JoinedSelectStatement<HasResultSet, dynamic> buildTagsWithCountsQuery(
  AppDatabase db,
) {
  final Expression<int> activeCountExpr = db.documents.id.count();
  return db.select(db.tags).join(<Join<HasResultSet, dynamic>>[
        leftOuterJoin(
          db.documentTags,
          db.documentTags.tagId.equalsExp(db.tags.id),
          useColumns: false,
        ),
        leftOuterJoin(
          db.documents,
          db.documents.id.equalsExp(db.documentTags.documentId) &
              db.documents.deletedAtMs.isNull(),
          useColumns: false,
        ),
      ])
      ..addColumns(<Expression<Object>>[activeCountExpr])
      ..groupBy(<Expression<Object>>[db.tags.id])
      ..orderBy(<OrderingTerm>[
        OrderingTerm.asc(db.tags.nameKey),
        OrderingTerm.asc(db.tags.id),
      ]);
}

/// Maps joined rows from [buildTagsWithCountsQuery] to [TagWithCount].
List<TagWithCount> mapTagsWithCounts(AppDatabase db, List<TypedResult> rows) {
  final Expression<int> activeCountExpr = db.documents.id.count();
  return rows.map((TypedResult row) {
    final TagRow tag = row.readTable(db.tags);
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

/// Deterministic union tag copier run INSIDE the caller's existing transaction
/// (for document duplicate and merge), ordered by `(createdAtMs ASC, id ASC)`.
Future<void> copyUnionTagsInTx(
  AppDatabase db, {
  required List<String> sourceDocIds,
  required String targetDocId,
  int maxTagsPerDocument = 10,
}) async {
  if (sourceDocIds.isEmpty || maxTagsPerDocument <= 0) return;
  final List<TypedResult> rows = await (db.selectOnly(db.tags, distinct: true)
        ..addColumns(<Expression<Object>>[db.tags.id, db.tags.createdAtMs])
        ..join(<Join<HasResultSet, dynamic>>[
          innerJoin(
            db.documentTags,
            db.documentTags.tagId.equalsExp(db.tags.id),
            useColumns: false,
          ),
        ])
        ..where(db.documentTags.documentId.isIn(sourceDocIds))
        ..orderBy(<OrderingTerm>[
          OrderingTerm.asc(db.tags.createdAtMs),
          OrderingTerm.asc(db.tags.id),
        ])
        ..limit(maxTagsPerDocument))
      .get();

  if (rows.isEmpty) return;
  final List<DocumentTagsCompanion> companions = <DocumentTagsCompanion>[
    for (final TypedResult row in rows)
      if (row.read(db.tags.id) != null)
        DocumentTagsCompanion.insert(
          documentId: targetDocId,
          tagId: row.read(db.tags.id)!,
        ),
  ];
  if (companions.isEmpty) return;
  await db.batch((Batch b) {
    b.insertAll(db.documentTags, companions, mode: InsertMode.insertOrIgnore);
  });
}
