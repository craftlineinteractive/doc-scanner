import '../../../core/database/app_database.dart';
import '../../../core/database/daos/settings_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/serial_write_queue.dart';
import '../domain/settings_store.dart';

/// Persistent Drift/SQLite implementation of [SettingsStore].
///
/// Serializes writes on the shared [SerialWriteQueue], logs counts/codes only,
/// and never logs setting values.
class DatabaseSettingsStore implements SettingsStore {
  DatabaseSettingsStore({
    required AppDatabase db,
    SerialWriteQueue? writeQueue,
  }) : this._internal(db, writeQueue ?? SerialWriteQueue());

  DatabaseSettingsStore._internal(this._db, this._queue);

  final AppDatabase _db;
  final SerialWriteQueue _queue;

  SettingsDao get _dao => _db.settingsDao;

  @override
  bool get isPersistent => true;

  @override
  Future<Map<String, String>> loadAll() async {
    try {
      return await _dao.getAll();
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Settings load failed', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      throw AppException(failure);
    }
  }

  @override
  Future<void> write(Map<String, String?> changes) async {
    if (changes.isEmpty) return;
    final Map<String, String> sets = <String, String>{};
    final List<String> removes = <String>[];
    for (final MapEntry<String, String?> entry in changes.entries) {
      validateSettingKey(entry.key);
      final String? value = entry.value;
      if (value == null) {
        removes.add(entry.key);
      } else {
        validateSettingValue(value);
        sets[entry.key] = value;
      }
    }

    try {
      await _queue.run('settings.write', () async {
        await _db.transaction(() async {
          if (sets.isNotEmpty) {
            await _dao.setMany(sets);
          }
          if (removes.isNotEmpty) {
            await _dao.removeMany(removes);
          }
        });
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Settings write failed', <String, Object?>{
        'failure': userMessage(failure).code,
        'count': changes.length,
      });
      throw AppException(failure);
    }
  }

  @override
  Future<void> resetExcept(Set<String> preserveKeys) async {
    for (final String key in preserveKeys) {
      validateSettingKey(key);
    }
    try {
      await _queue.run('settings.reset', () async {
        await _dao.removeAllExcept(preserveKeys);
      });
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Settings reset failed', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      throw AppException(failure);
    }
  }

  @override
  Stream<Map<String, String>> watch() => _dao.watchAll();

  @override
  Future<void> dispose() async {}
}
