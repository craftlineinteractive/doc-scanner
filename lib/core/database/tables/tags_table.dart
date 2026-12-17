// Drift column `.check(column...)` expressions intentionally reference the
// column getter itself inside the builder definition.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

import 'documents_table.dart';

/// Persistent user-defined tag definitions (`nameKey` is globally unique).
@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().check(name.trim().length.isBiggerThanValue(0))();
  TextColumn get nameKey =>
      text().unique().check(nameKey.trim().length.isBiggerThanValue(0))();
  TextColumn get colorKey => text()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Many-to-many link table between [Documents] and [Tags].
@DataClassName('DocumentTagRow')
@TableIndex(
  name: 'idx_doc_tags_tag_doc',
  columns: <Symbol>{#tagId, #documentId},
)
class DocumentTags extends Table {
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{documentId, tagId};
}
