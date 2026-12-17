// Drift column `.check(column...)` expressions intentionally reference the
// column getter itself inside the builder definition.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

import 'folders_table.dart';

/// Persistent scanned document metadata table (`deletedAtMs == null` means active).
@DataClassName('DocumentRow')
@TableIndex(
  name: 'idx_docs_active_folder_mod',
  columns: <Symbol>{#deletedAtMs, #folderId, #modifiedAtMs},
)
@TableIndex(
  name: 'idx_docs_active_fav_mod',
  columns: <Symbol>{#deletedAtMs, #isFavorite, #modifiedAtMs},
)
@TableIndex(
  name: 'idx_docs_active_title',
  columns: <Symbol>{#deletedAtMs, #titleKey},
)
@TableIndex(
  name: 'idx_docs_active_opened',
  columns: <Symbol>{#deletedAtMs, #lastOpenedAtMs},
)
@TableIndex(
  name: 'idx_docs_active_size',
  columns: <Symbol>{#deletedAtMs, #sizeBytes},
)
@TableIndex(
  name: 'idx_docs_active_pages',
  columns: <Symbol>{#deletedAtMs, #pageCount},
)
class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get title =>
      text().check(title.trim().length.isBiggerThanValue(0))();
  TextColumn get titleKey =>
      text().check(titleKey.trim().length.isBiggerThanValue(0))();
  TextColumn get folderId => text()
      .nullable()
      .references(Folders, #id, onDelete: KeyAction.setNull)();
  IntColumn get pageCount => integer()
      .withDefault(const Constant<int>(0))
      .check(pageCount.isBiggerOrEqualValue(0))();
  IntColumn get sizeBytes => integer()
      .withDefault(const Constant<int>(0))
      .check(sizeBytes.isBiggerOrEqualValue(0))();
  BoolColumn get isFavorite =>
      boolean().withDefault(const Constant<bool>(false))();
  BoolColumn get isLocked =>
      boolean().withDefault(const Constant<bool>(false))();
  IntColumn get syncedAtMs => integer().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get modifiedAtMs => integer()();
  IntColumn get lastOpenedAtMs => integer().nullable()();
  IntColumn get deletedAtMs => integer().nullable()();
  TextColumn get deletedWithFolderId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
