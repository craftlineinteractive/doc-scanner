import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import '../utils/id_generator.dart';
import 'daos/documents_dao.dart';
import 'daos/folders_dao.dart';
import 'daos/pages_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/tags_dao.dart';
import 'daos/trash_dao.dart';
import 'schema_versions.dart';
import 'tables/documents_table.dart';
import 'tables/folders_table.dart';
import 'tables/pages_table.dart';
import 'tables/settings_table.dart';
import 'tables/tags_table.dart';

part 'app_database.g.dart';

/// Current relational schema version.
const int kAppSchemaVersion = 4;

/// Set in the settings table when an older library is upgraded: neither the
/// sample folder nor "Start like a Pro" comes for it.
const List<String> kNewInstallMarkers = <String>[
  kSampleLibraryDoneKey,
  'first_run.pro_start_shown',
];

/// Written together with the sample folder, so it is made only once.
const String kSampleLibraryDoneKey = 'first_run.sample_library_done';

/// Central Drift database for Doc Scanner metadata and relational integrity.
///
/// Must only be instantiated via `DatabaseOpener` (in `productionOverrides`)
/// or with isolated test executors (`NativeDatabase.memory()`, `TempDirScope`).
@DriftDatabase(
  tables: <Type>[
    Folders,
    Documents,
    Pages,
    Tags,
    DocumentTags,
    AppSettingsTable,
  ],
  daos: <Type>[
    FoldersDao,
    DocumentsDao,
    PagesDao,
    TagsDao,
    TrashDao,
    SettingsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(
    super.e, {
    DateTime Function()? clock,
    IdGenerator? idGenerator,
  }) : _clock = clock ?? DateTime.now,
       idGenerator = idGenerator ?? IdGenerator();

  AppDatabase.connect(
    DatabaseConnection super.connection, {
    DateTime Function()? clock,
    IdGenerator? idGenerator,
  }) : _clock = clock ?? DateTime.now,
       idGenerator = idGenerator ?? IdGenerator();

  final DateTime Function() _clock;

  /// Shared ID generator reused by child DAOs when none is explicitly injected.
  final IdGenerator idGenerator;

  /// Returns UTC milliseconds since epoch from the injected [clock].
  int defaultClockMs() => _clock().toUtc().millisecondsSinceEpoch;

  bool _openedSuccessfully = false;

  @override
  int get schemaVersion => 4;

  @override
  Future<void> close() async {
    try {
      await super.close();
    } catch (_) {
      // Lazy opens (LazyDatabase / DatabaseConnection.delayed) replay open
      // exceptions on close() if opening never completed. Suppress only when
      // the database never finished opening cleanly.
      if (_openedSuccessfully) {
        rethrow;
      }
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from > to) {
        throw const AppException(AppFailure.unsupported());
      }
      await stepByStep(
        from1To2: (Migrator migrator, Schema2 schema) async {
          await migrator.createTable(schema.appSettings);
        },
        from2To3: (Migrator migrator, Schema3 schema) async {
          await migrator.addColumn(schema.pages, schema.pages.cropCorners);
          await migrator.addColumn(schema.pages, schema.pages.cropShapeKey);
          await migrator.addColumn(schema.pages, schema.pages.contentDegrees);
          await migrator.addColumn(schema.pages, schema.pages.isFlipped);
          await migrator.addColumn(schema.pages, schema.pages.filterStrength);
        },
        from3To4: (Migrator migrator, Schema4 schema) async {
          await migrator.addColumn(schema.folders, schema.folders.parentId);
          await migrator.addColumn(
            schema.folders,
            schema.folders.deletedWithFolderId,
          );
          // Things for a new user only; whoever upgrades is not one.
          for (final String key in kNewInstallMarkers) {
            await customStatement(
              'INSERT OR IGNORE INTO app_settings (key, value, updated_at_ms) '
              'VALUES (?, ?, ?)',
              <Object>[key, 'true', defaultClockMs()],
            );
          }
        },
      )(m, from, to);
    },
    beforeOpen: (OpeningDetails details) async {
      final int? existingVersion = details.versionBefore;
      if (existingVersion != null && existingVersion > schemaVersion) {
        throw const AppException(AppFailure.unsupported());
      }

      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA synchronous = NORMAL');
      await customStatement('PRAGMA busy_timeout = 5000');

      if (kDebugMode || kProfileMode) {
        await _runDebugIntegrityChecks();
      }
      _openedSuccessfully = true;
    },
  );

  Future<void> _runDebugIntegrityChecks() async {
    final List<QueryRow> integrityRows = await customSelect(
      'PRAGMA integrity_check',
    ).get();
    final String integrityStatus = integrityRows.isEmpty
        ? 'empty'
        : (integrityRows.first.data.values.first?.toString() ?? 'unknown');

    final List<QueryRow> fkViolations = await customSelect(
      'PRAGMA foreign_key_check',
    ).get();

    AppLogger.instance.d('SQLite pre-flight check complete', <String, Object?>{
      'schemaVersion': schemaVersion,
      'integrityOk': integrityStatus.toLowerCase() == 'ok',
      'fkViolationCount': fkViolations.length,
    });
  }
}
