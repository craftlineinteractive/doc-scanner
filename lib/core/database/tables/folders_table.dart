// Drift column `.check(column...)` expressions intentionally reference the
// column getter itself inside the builder definition.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

/// Persistent folder metadata table (`deletedAtMs == null` means active).
@DataClassName('FolderRow')
@TableIndex(
  name: 'idx_folders_active_name',
  columns: <Symbol>{#deletedAtMs, #nameKey},
)
class Folders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().check(name.trim().length.isBiggerThanValue(0))();
  TextColumn get nameKey =>
      text().check(nameKey.trim().length.isBiggerThanValue(0))();
  TextColumn get colorKey => text()();
  TextColumn get iconKey => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get modifiedAtMs => integer()();
  IntColumn get deletedAtMs => integer().nullable()();

  /// The folder this one is in, or null at the top.
  TextColumn get parentId => text()
      .nullable()
      .references(Folders, #id, onDelete: KeyAction.setNull)();

  /// Set when this folder went to the Trash as part of another one.
  TextColumn get deletedWithFolderId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
