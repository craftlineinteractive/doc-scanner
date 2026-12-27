import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import 'app_database.dart';
import 'natural_order.dart';

/// Private subdirectory inside [getApplicationSupportDirectory] holding the DB.
const String kDatabaseFolderName = 'db';

/// SQLite filename inside [kDatabaseFolderName].
const String kDatabaseFileName = 'doc_scanner.sqlite';

/// Schema version that introduced `app_settings`.
const int _kMarkersSchemaVersion = 4;
const int _kSettingsSchemaVersion = 2;

/// Opens [AppDatabase] lazily in a background isolate with pre-flight
/// downgrade and corruption checks.
class DatabaseOpener {
  const DatabaseOpener._();

  static AppDatabase? _activeProductionDb;
  static Future<void>? _pendingClose;

  /// Production handles created since launch; tests assert boot adds only one.
  @visibleForTesting
  static int productionOpenCount = 0;

  /// The app's current production handle, if one is open.
  static AppDatabase? get activeProduction => _activeProductionDb;

  /// True while a production [AppDatabase] instance is active or closing.
  static bool get hasActiveOrClosingProductionDb =>
      _activeProductionDb != null || _pendingClose != null;

  /// Closes any active production [AppDatabase] and awaits in-flight closes
  /// before another instance opens the same SQLite file.
  static Future<void> closeActiveProduction() async {
    while (_pendingClose != null) {
      try {
        await _pendingClose;
      } catch (_) {}
    }
    final AppDatabase? active = _activeProductionDb;
    if (active != null) {
      _activeProductionDb = null;
      final Future<void> closing = active.close();
      _pendingClose = closing;
      try {
        await closing;
      } finally {
        if (identical(_pendingClose, closing)) {
          _pendingClose = null;
        }
      }
    }
  }

  /// Reads [keys] from `app_settings` straight from the file, before `runApp`,
  /// without starting Drift or its isolate. The file is never written.
  ///
  /// Returns an empty map when nothing can be saved yet: no database file, or
  /// one still on the schema before `app_settings` existed.
  static Future<Map<String, String>> readSettingsReadOnly(
    Set<String> keys,
  ) async {
    await _waitForPendingClose();
    final File file = await resolveProductionDatabaseFile();
    if (!await file.exists() || await file.length() == 0) {
      return const <String, String>{};
    }
    Database? db;
    try {
      db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      db.execute('PRAGMA busy_timeout = 500');
      final int version =
          db.select('PRAGMA user_version').first.values.first! as int;
      if (version > kAppSchemaVersion) {
        throw const AppException(AppFailure.unsupported());
      }
      if (version < _kSettingsSchemaVersion) return const <String, String>{};
      return <String, String>{
        // The upgrade writes these, but it runs after the first frame.
        if (version < _kMarkersSchemaVersion)
          for (final String key in kNewInstallMarkers)
            if (keys.contains(key)) key: 'true',
        for (final Row row in db.select('SELECT key, value FROM app_settings'))
          if (keys.contains(row['key']))
            row['key'] as String: row['value'] as String,
      };
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw AppException(failureFromError(error, stackTrace));
    } finally {
      db?.close();
    }
  }

  /// Registers [db] closure when its owning provider container disposes.
  ///
  /// [waitFor] is evaluated after the container finished disposing, so writes
  /// queued by other providers' disposal still reach the open database.
  static void scheduleProductionClose(
    AppDatabase db, {
    Future<void> Function()? waitFor,
  }) {
    if (identical(_activeProductionDb, db)) {
      _activeProductionDb = null;
    }
    final Future<void>? previous = _pendingClose;
    final Future<void> closing = Future<void>(() async {
      if (waitFor != null) {
        try {
          await waitFor();
        } catch (_) {}
      }
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      await db.close();
    });
    _pendingClose = closing;
    closing.whenComplete(() {
      if (identical(_pendingClose, closing)) {
        _pendingClose = null;
      }
    });
  }

  static Future<void> _waitForPendingClose() async {
    while (_pendingClose != null) {
      try {
        await _pendingClose;
      } catch (_) {}
    }
  }

  /// Resolves the private application support file path (`ApplicationSupportDirectory`).
  static Future<File> resolveProductionDatabaseFile() async {
    final Directory supportDir = await getApplicationSupportDirectory();
    final Directory dbDir = Directory(
      '${supportDir.path}${Platform.pathSeparator}$kDatabaseFolderName',
    );
    if (!await dbDir.exists()) {
      await dbDir.create(recursive: true);
    }
    return File(
      '${dbDir.path}${Platform.pathSeparator}$kDatabaseFileName',
    );
  }

  /// Lazily opens the production database using [driftDatabase] background
  /// isolate configuration and app-private support storage.
  ///
  /// Self-tests pass [track] `false` so their extra short-lived handle never
  /// replaces the app's own handle in the close bookkeeping.
  static AppDatabase openProduction({
    String name = 'doc_scanner',
    bool track = true,
  }) {
    final AppDatabase db = AppDatabase(
      LazyDatabase(() async {
        await _waitForPendingClose();
        final File file = await resolveProductionDatabaseFile();
        await _verifyVersionCompatibleReadOnly(file);
        AppLogger.instance.d(
          'Prepared database location',
          <String, Object?>{'location': 'ApplicationSupportDirectory'},
        );
        return driftDatabase(
          name: name,
          native: DriftNativeOptions(
            databasePath: () async => file.path,
            setup: registerNaturalOrder,
          ),
        );
      }),
    );
    if (track) {
      productionOpenCount++;
      _activeProductionDb = db;
    }
    return db;
  }

  /// Lazily opens [file] in a Drift background isolate with read-only
  /// downgrade compatibility verification before writing.
  static AppDatabase openFileInBackground(File file) {
    return AppDatabase(
      LazyDatabase(() async {
        if (!await file.parent.exists()) {
          await file.parent.create(recursive: true);
        }
        await _verifyVersionCompatibleReadOnly(file);
        return NativeDatabase.createBackgroundConnection(
          file,
          setup: registerNaturalOrder,
        );
      }),
    );
  }

  /// Opens an existing non-empty database strictly read-only to verify its
  /// `PRAGMA user_version` does not exceed [expectedVersion] without altering
  /// a single byte.
  @visibleForTesting
  static Future<void> verifyVersionCompatibleReadOnly(
    File file, {
    int expectedVersion = kAppSchemaVersion,
  }) => _verifyVersionCompatibleReadOnly(
    file,
    expectedVersion: expectedVersion,
  );

  /// Opens an existing non-empty database strictly read-only to inspect
  /// `PRAGMA user_version` (including active `-wal` changes) without altering
  /// a single byte.
  static Future<void> _verifyVersionCompatibleReadOnly(
    File file, {
    int expectedVersion = kAppSchemaVersion,
  }) async {
    if (!await file.exists() || await file.length() == 0) {
      return;
    }

    Database? readOnlyDb;
    try {
      readOnlyDb = sqlite3.open(file.path, mode: OpenMode.readOnly);
      readOnlyDb.execute('PRAGMA busy_timeout = 5000');
      final ResultSet rows = readOnlyDb.select('PRAGMA user_version');
      final int userVersion = rows.isEmpty
          ? 0
          : (rows.first.values.first as int? ?? 0);
      if (userVersion > expectedVersion) {
        throw const AppException(AppFailure.unsupported());
      }
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw AppException(failureFromError(error, stackTrace));
    } finally {
      readOnlyDb?.close();
    }
  }
}

/// Summary of an explicit [DatabaseRecovery.quarantine] operation.
class QuarantineResult {
  const QuarantineResult({
    required this.quarantinedCount,
    required this.timestampMs,
  });

  final int quarantinedCount;
  final int timestampMs;
}

/// Explicit recovery helpers for damaged database files.
///
/// Never invoked automatically inside [DatabaseOpener]; callers must ask the
/// user or run explicit recovery UI before calling [quarantine].
class DatabaseRecovery {
  const DatabaseRecovery._();

  /// Renames [dbFile] to `<name>.corrupt-<timestamp>` alongside its `-wal` and
  /// `-shm` companion files (`<name>.corrupt-<timestamp>-wal`, etc.) when present.
  static Future<QuarantineResult> quarantine(
    File dbFile, {
    DateTime Function()? clock,
  }) async {
    final int timestampMs =
        (clock ?? DateTime.now)().toUtc().millisecondsSinceEpoch;
    final String baseTarget = '${dbFile.path}.corrupt-$timestampMs';

    final List<(File source, String destinationPath)> targets =
        <(File, String)>[
          (dbFile, baseTarget),
          (File('${dbFile.path}-wal'), '$baseTarget-wal'),
          (File('${dbFile.path}-shm'), '$baseTarget-shm'),
        ];

    int moved = 0;
    try {
      for (final (File source, String destinationPath) in targets) {
        if (await source.exists()) {
          await source.rename(destinationPath);
          moved++;
        }
      }
    } catch (error, stackTrace) {
      throw AppException(failureFromError(error, stackTrace));
    }

    AppLogger.instance.w(
      'Quarantined unreadable database files',
      <String, Object?>{'fileCount': moved},
    );
    return QuarantineResult(
      quarantinedCount: moved,
      timestampMs: timestampMs,
    );
  }
}
