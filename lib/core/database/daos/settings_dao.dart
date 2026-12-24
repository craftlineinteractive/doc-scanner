import 'package:drift/drift.dart';

import '../../errors/app_failure.dart';
import '../../logging/app_logger.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/settings_table.dart';

part 'settings_dao.g.dart';

/// Strict regex permitting 1..64 lowercase ASCII letters, digits, dots, underscores.
final RegExp kSettingsKeyPattern = RegExp(r'^[a-z0-9._]{1,64}$');

/// Maximum permitted length of any persisted setting string value.
const int kMaxSettingValueLength = 4096;

/// Validates a setting [key] against length (`1..64`) and allowed characters.
void validateSettingKey(String key) {
  if (!kSettingsKeyPattern.hasMatch(key)) {
    throw const AppException(AppFailure.invalidData());
  }
}

/// Validates a setting [value] against length (`0..4096`).
void validateSettingValue(String value) {
  if (value.length > kMaxSettingValueLength) {
    throw const AppException(AppFailure.invalidData());
  }
}

/// Transactional key-value data access for `app_settings`.
///
/// Logs counts and non-sensitive key names only — NEVER logs setting values.
@DriftAccessor(tables: <Type>[AppSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs;

  final ClockMs _clockMs;

  /// Reads one value by [key], or `null` if absent.
  Future<String?> get(String key) async {
    validateSettingKey(key);
    final AppSettingRow? row = await (select(
      appSettingsTable,
    )..where(($AppSettingsTableTable t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Reads a subset of keys inside one query (key -> value for existing rows).
  Future<Map<String, String>> getMany(Iterable<String> keys) async {
    final List<String> list = keys.toList(growable: false);
    for (final String key in list) {
      validateSettingKey(key);
    }
    if (list.isEmpty) return const <String, String>{};
    final List<AppSettingRow> rows =
        await (select(appSettingsTable)
              ..where(($AppSettingsTableTable t) => t.key.isIn(list))
              ..orderBy(<OrderingTerm Function($AppSettingsTableTable)>[
                ($AppSettingsTableTable t) => OrderingTerm.asc(t.key),
              ]))
            .get();
    return <String, String>{
      for (final AppSettingRow row in rows) row.key: row.value,
    };
  }

  /// Reads all rows ordered by key ascending.
  Future<Map<String, String>> getAll() async {
    final List<AppSettingRow> rows =
        await (select(appSettingsTable)..orderBy(
              <OrderingTerm Function($AppSettingsTableTable)>[
                ($AppSettingsTableTable t) => OrderingTerm.asc(t.key),
              ],
            ))
            .get();
    return <String, String>{
      for (final AppSettingRow row in rows) row.key: row.value,
    };
  }

  /// Reactive stream of all stored key -> value entries ordered by key.
  Stream<Map<String, String>> watchAll() {
    return (select(appSettingsTable)..orderBy(
          <OrderingTerm Function($AppSettingsTableTable)>[
            ($AppSettingsTableTable t) => OrderingTerm.asc(t.key),
          ],
        ))
        .watch()
        .map(
          (List<AppSettingRow> rows) => <String, String>{
            for (final AppSettingRow row in rows) row.key: row.value,
          },
        );
  }

  /// Lists stored key names only (ordered, zero values exposed).
  Future<List<String>> listKeys() async {
    final List<AppSettingRow> rows = await (select(appSettingsTable)
          ..orderBy(<OrderingTerm Function($AppSettingsTableTable)>[
            ($AppSettingsTableTable t) => OrderingTerm.asc(t.key),
          ]))
        .get();
    return rows.map((AppSettingRow r) => r.key).toList(growable: false);
  }

  /// Returns total row count in `app_settings`.
  Future<int> countKeys() async {
    final Expression<int> cnt = appSettingsTable.key.count();
    final TypedResult row = await (selectOnly(
      appSettingsTable,
    )..addColumns(<Expression<Object>>[cnt])).getSingle();
    return row.read(cnt) ?? 0;
  }

  /// Upserts one [key] -> [value].
  Future<void> set(String key, String value, {int? nowMs}) =>
      setMany(<String, String>{key: value}, nowMs: nowMs);

  /// Atomically upserts all entries of [changes] in one SQLite transaction.
  Future<void> setMany(Map<String, String> changes, {int? nowMs}) async {
    for (final MapEntry<String, String> entry in changes.entries) {
      validateSettingKey(entry.key);
      validateSettingValue(entry.value);
    }
    if (changes.isEmpty) return;
    final int ts = nowMs ?? _clockMs();
    await transaction(() async {
      for (final MapEntry<String, String> entry in changes.entries) {
        await into(appSettingsTable).insertOnConflictUpdate(
          AppSettingsTableCompanion.insert(
            key: entry.key,
            value: entry.value,
            updatedAtMs: ts,
          ),
        );
      }
    });
    AppLogger.instance.d('Settings updated', <String, Object?>{
      'count': changes.length,
    });
  }

  /// Removes a single [key].
  Future<void> remove(String key) => removeMany(<String>[key]);

  /// Removes all [keys] in one SQLite transaction.
  Future<void> removeMany(Iterable<String> keys) async {
    final List<String> list = keys.toList(growable: false);
    for (final String key in list) {
      validateSettingKey(key);
    }
    if (list.isEmpty) return;
    await transaction(() async {
      await (delete(
        appSettingsTable,
      )..where(($AppSettingsTableTable t) => t.key.isIn(list))).go();
    });
    AppLogger.instance.d('Settings removed', <String, Object?>{
      'count': list.length,
    });
  }

  /// Atomically deletes all rows except keys in [preserveKeys] (Reset Settings).
  Future<int> removeAllExcept(Iterable<String> preserveKeys) async {
    final List<String> keep = preserveKeys.toList(growable: false);
    for (final String key in keep) {
      validateSettingKey(key);
    }
    final int deleted = await transaction(() async {
      if (keep.isEmpty) {
        return delete(appSettingsTable).go();
      }
      return (delete(
        appSettingsTable,
      )..where(($AppSettingsTableTable t) => t.key.isNotIn(keep))).go();
    });
    AppLogger.instance.i('Settings reset completed', <String, Object?>{
      'removedCount': deleted,
      'preservedCount': keep.length,
    });
    return deleted;
  }
}
