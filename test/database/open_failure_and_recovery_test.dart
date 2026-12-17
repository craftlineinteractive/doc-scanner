import 'dart:io';
import 'dart:math';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/temp_dir_scope.dart';

void main() {
  late TempDirScope tempDir;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    tempDir = await TempDirScope.create(prefix: 'doc_db_open_');
  });

  tearDown(() async {
    AppLogger.resetInstance();
    await tempDir.dispose();
  });

  group('IdGenerator', () {
    test('generates 32 lowercase hex chars with 10,000 unique IDs and supports injected Random', () {
      final IdGenerator generator = IdGenerator();
      final RegExp hex32 = RegExp(r'^[0-9a-f]{32}$');
      final Set<String> ids = <String>{};

      for (int i = 0; i < 10000; i++) {
        final String id = generator.nextId();
        expect(hex32.hasMatch(id), isTrue, reason: 'Invalid hex id: $id');
        ids.add(id);
      }
      expect(ids.length, 10000);

      final IdGenerator deterministicA = IdGenerator(Random(42));
      final IdGenerator deterministicB = IdGenerator(Random(42));
      expect(deterministicA.nextId(), deterministicB.nextId());
    });
  });

  group('failureFromError SQLite mapping & DriftRemoteException unwrapping', () {
    test('maps every specified SQLite primary and extended result code', () {
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 13, message: 'disk full'),
        ),
        isA<StorageFullFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 10, message: 'io err'),
        ),
        isA<StorageUnavailableFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 14, message: 'cantopen'),
        ),
        isA<StorageUnavailableFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 11, message: 'corrupt'),
        ),
        isA<InvalidDataFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 26, message: 'notadb'),
        ),
        isA<InvalidDataFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 787, message: 'fk constraint'),
        ),
        isA<InvalidDataFailure>(),
      );
      expect(
        failureFromError(SqliteException(extendedResultCode: 5, message: 'busy')),
        isA<TimeoutFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 6, message: 'locked'),
        ),
        isA<TimeoutFailure>(),
      );
      expect(
        failureFromError(
          SqliteException(extendedResultCode: 1, message: 'generic error'),
        ),
        isA<UnknownFailure>(),
      );
    });

    test('maps fallback SQLite messages when exception type is stripped across isolates', () {
      expect(
        failureFromError(Exception('SqliteException(2067): constraint failed')),
        isA<InvalidDataFailure>(),
      );
      expect(
        failureFromError(Exception('SqliteException(5): database is locked')),
        isA<TimeoutFailure>(),
      );
      expect(
        failureFromError(Exception('SqliteException(13): database or disk is full')),
        isA<StorageFullFailure>(),
      );
      expect(
        failureFromError(Exception('SqliteException(14): unable to open database file')),
        isA<StorageUnavailableFailure>(),
      );
    });
  });

  group('Real background isolate error mapping, downgrade protection & quarantine', () {
    test('constraint, locked, and garbage file errors map via background isolate', () async {
      // 1. Forced constraint violation over background isolate
      final File constraintFile = tempDir.file('constraint.sqlite');
      final AppDatabase db = DatabaseOpener.openFileInBackground(constraintFile);
      await db.customSelect('SELECT 1').get();

      Object? constraintError;
      try {
        await db.customStatement(
          "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) "
          "VALUES ('t1', '', '', 'indigo', 1000)",
        );
      } catch (e) {
        constraintError = e;
      }
      expect(constraintError, isNotNull);
      // Confirm Drift wraps isolate exceptions in DriftRemoteException or exposes SqliteException cleanly.
      expect(
        constraintError is DriftRemoteException || constraintError is SqliteException,
        isTrue,
      );
      expect(failureFromError(constraintError!), isA<InvalidDataFailure>());
      await db.close();

      // 2. Locked database over background isolate (lock acquired after open)
      final File lockedFile = tempDir.file('locked.sqlite');
      final AppDatabase lockedDb = DatabaseOpener.openFileInBackground(lockedFile);
      await lockedDb.customSelect('SELECT 1').get();

      final Database locker = sqlite3.open(lockedFile.path);
      locker.execute('BEGIN IMMEDIATE;');
      Object? lockError;
      try {
        await lockedDb.customStatement(
          "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) "
          "VALUES ('t_lock', 'Lock', 'lock', 'indigo', 1000)",
        );
      } catch (e) {
        lockError = e;
      } finally {
        locker.execute('ROLLBACK;');
        locker.close();
        await lockedDb.close();
      }
      expect(lockError, isNotNull);
      expect(lockError, isA<DriftRemoteException>());
      expect(failureFromError(lockError!), isA<TimeoutFailure>());

      // 3. Garbage file over background isolate
      final File garbageFile = tempDir.file('garbage.sqlite');
      garbageFile.writeAsStringSync('not a valid sqlite header or payload');
      final AppDatabase garbageDb = DatabaseOpener.openFileInBackground(garbageFile);
      Object? garbageError;
      try {
        await garbageDb.customSelect('SELECT 1').get();
      } catch (e) {
        garbageError = e;
      } finally {
        await garbageDb.close();
      }
      expect(garbageError, isNotNull);
      expect(failureFromError(garbageError!), isA<InvalidDataFailure>());

      // Verify wrapped runtime shape on background isolate failures.
      expect(constraintError, isA<DriftRemoteException>());
      final DriftRemoteException remoteConstraint =
          constraintError as DriftRemoteException;
      expect(remoteConstraint.remoteCause, isA<SqliteException>());
    });

    test('WAL file at user_version 99 throws UnsupportedFailure without altering DB or -wal bytes', () async {
      final File dbFile = tempDir.file('future_v99.sqlite');
      final File walFile = File('${dbFile.path}-wal');

      final Database raw = sqlite3.open(dbFile.path);
      raw.execute('PRAGMA journal_mode = WAL;');
      raw.execute('CREATE TABLE t (id INTEGER PRIMARY KEY);');
      raw.execute('INSERT INTO t VALUES (1);');
      raw.execute('PRAGMA user_version = 99;');
      // Keep an uncheckpointed write in -wal before closing so -wal exists with v99 frame.
      expect(walFile.existsSync(), isTrue);
      raw.close();

      final List<int> beforeDbBytes = dbFile.readAsBytesSync();
      final List<int> beforeWalBytes = walFile.existsSync()
          ? walFile.readAsBytesSync()
          : const <int>[];

      final AppDatabase openerDb = DatabaseOpener.openFileInBackground(dbFile);
      Object? openError;
      try {
        await openerDb.customSelect('SELECT 1').get();
      } catch (e) {
        openError = e;
      } finally {
        await openerDb.close();
      }

      expect(openError, isNotNull);
      expect(failureFromError(openError!), isA<UnsupportedFailure>());
      expect(dbFile.readAsBytesSync(), beforeDbBytes);
      expect(
        walFile.existsSync() ? walFile.readAsBytesSync() : const <int>[],
        beforeWalBytes,
      );
    });

    test('quarantine renames corrupt DB, -wal, and -shm companions and allows fresh open', () async {
      final File corruptFile = tempDir.file('broken.sqlite');
      final File walFile = File('${corruptFile.path}-wal');
      final File shmFile = File('${corruptFile.path}-shm');
      corruptFile.writeAsStringSync('corrupt primary');
      walFile.writeAsStringSync('corrupt wal');
      shmFile.writeAsStringSync('corrupt shm');

      final QuarantineResult quarantined = await DatabaseRecovery.quarantine(
        corruptFile,
        clock: () => DateTime.utc(2026, 12, 17, 10, 30),
      );

      expect(quarantined.quarantinedCount, 3);
      expect(corruptFile.existsSync(), isFalse);
      expect(walFile.existsSync(), isFalse);
      expect(shmFile.existsSync(), isFalse);

      final String prefix = '${corruptFile.path}.corrupt-${quarantined.timestampMs}';
      expect(File(prefix).existsSync(), isTrue);
      expect(File('$prefix-wal').existsSync(), isTrue);
      expect(File('$prefix-shm').existsSync(), isTrue);

      final AppDatabase freshDb = DatabaseOpener.openFileInBackground(corruptFile);
      await freshDb.customSelect('SELECT 1').get();
      await freshDb.close();
      expect(corruptFile.existsSync(), isTrue);
    });

    test('appDatabaseProvider throws UnimplementedError unless overridden', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        () => container.read(appDatabaseProvider),
        throwsA(
          isA<ProviderException>().having(
            (ProviderException p) => p.exception,
            'exception',
            isA<UnimplementedError>(),
          ),
        ),
      );
    });
  });
}
