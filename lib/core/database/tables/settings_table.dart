// Drift column `.check(column...)` expressions intentionally reference the
// column getter itself inside the builder definition.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

/// Persistent schema v2 key-value store for user settings & first-run flags.
@DataClassName('AppSettingRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text().check(key.length.isBetweenValues(1, 64))();

  TextColumn get value => text().check(value.length.isBetweenValues(0, 4096))();

  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
