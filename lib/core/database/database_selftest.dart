import 'dart:io';

import 'package:drift/drift.dart' show Value;

import '../constants/app_limits.dart';
import '../storage/vault_layout.dart';
import 'app_database.dart';
import 'daos/documents_dao.dart';
import 'daos/folders_dao.dart';
import 'daos/pages_dao.dart';
import 'daos/tags_dao.dart';
import 'daos/trash_dao.dart';
import 'database_models.dart';

/// Result of a single step in [runDatabaseSelfTest].
class DbSelfTestStep {
  const DbSelfTestStep({required this.name, required this.passed});

  final String name;
  final bool passed;
}

/// Summary report from [runDatabaseSelfTest].
class DbSelfTestReport {
  const DbSelfTestReport({
    required this.schemaVersion,
    required this.steps,
    this.failedStep,
  });

  final int schemaVersion;
  final List<DbSelfTestStep> steps;
  final String? failedStep;

  bool get passed => failedStep == null;
}

/// Safe metadata snapshot displayed by `/dev/database` (contains zero user content).
class DbDiagnosticsSnapshot {
  const DbDiagnosticsSnapshot({
    required this.schemaVersion,
    required this.journalMode,
    required this.foreignKeysOn,
    required this.fileSizeBytes,
    required this.pageSizeBytes,
    required this.integrityCheck,
    required this.rowCounts,
  });

  final int schemaVersion;
  final String journalMode;
  final bool foreignKeysOn;
  final int fileSizeBytes;
  final int pageSizeBytes;
  final String integrityCheck;
  final Map<String, int> rowCounts;
}

class _SelfTestRollback implements Exception {
  const _SelfTestRollback();
}

/// Queries SQLite pragmas and table counts without reading any user names/titles.
Future<DbDiagnosticsSnapshot> inspectDatabase(
  AppDatabase db, {
  File? dbFile,
}) async {
  Future<Object?> scalar(String pragmaSql) async {
    final rows = await db.customSelect(pragmaSql).get();
    if (rows.isEmpty || rows.first.data.values.isEmpty) return null;
    return rows.first.data.values.first;
  }

  final int schemaVer = (await scalar('PRAGMA user_version') as int?) ?? 0;
  final String journal =
      (await scalar('PRAGMA journal_mode'))?.toString() ?? 'unknown';
  final int fkInt = (await scalar('PRAGMA foreign_keys') as int?) ?? 0;
  final int pageSize = (await scalar('PRAGMA page_size') as int?) ?? 0;
  final String integrity =
      (await scalar('PRAGMA integrity_check'))?.toString() ?? 'unknown';

  Future<int> tableCount(String table) async {
    final int? count = (await scalar('SELECT COUNT(*) FROM $table')) as int?;
    return count ?? 0;
  }

  final Map<String, int> counts = <String, int>{
    'folders': await tableCount('folders'),
    'documents': await tableCount('documents'),
    'pages': await tableCount('pages'),
    'tags': await tableCount('tags'),
    'document_tags': await tableCount('document_tags'),
    'app_settings': await tableCount('app_settings'),
  };

  int sizeBytes = 0;
  if (dbFile != null && await dbFile.exists()) {
    sizeBytes = await dbFile.length();
  }

  return DbDiagnosticsSnapshot(
    schemaVersion: schemaVer,
    journalMode: journal,
    foreignKeysOn: fkInt == 1,
    fileSizeBytes: sizeBytes,
    pageSizeBytes: pageSize,
    integrityCheck: integrity,
    rowCounts: counts,
  );
}

/// Executes an end-to-end CRUD/trash cycle inside a rolled-back transaction so
/// no test rows remain in [db]. Logs/emits step names only, never user data.
Future<DbSelfTestReport> runDatabaseSelfTest(AppDatabase db) async {
  final List<DbSelfTestStep> completed = <DbSelfTestStep>[];
  String currentStep = 'insertFolder';
  String? failedStep;

  int clockNow = 1700000000000;
  int nextNow() => clockNow += 1000;

  final FoldersDao folders = FoldersDao(db, clockMs: nextNow);
  final DocumentsDao docs = DocumentsDao(db, clockMs: nextNow);
  final PagesDao pages = PagesDao(db, clockMs: nextNow);
  final TagsDao tags = TagsDao(db, clockMs: nextNow);
  final TrashDao trash = TrashDao(db, clockMs: nextNow);

  try {
    await db.transaction<void>(() async {
      currentStep = 'insertFolder';
      final DbWriteResult<FolderRow> fRes = await folders.create(
        name: '__selftest_folder',
        colorKey: 'indigo',
        iconKey: 'folder',
      );
      if (fRes is! DbWriteOk<FolderRow>) {
        throw StateError('folder create failed');
      }
      final FolderRow folder = fRes.value;
      completed.add(const DbSelfTestStep(name: 'insertFolder', passed: true));

      currentStep = 'insertDocumentAndPages';
      final String p0 = VaultLayout.pageOriginal(
        folder.id,
        '00000000000000000000000000000001',
        'jpg',
      );
      final String p1 = VaultLayout.pageOriginal(
        folder.id,
        '00000000000000000000000000000002',
        'jpg',
      );
      final DbWriteResult<DocumentRow> dRes = await docs.createWithPages(
        title: '__selftest_doc',
        folderId: folder.id,
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: p0, sizeBytes: 120),
          NewPageInput(originalRelPath: p1, sizeBytes: 180),
        ],
      );
      if (dRes is! DbWriteOk<DocumentRow>) {
        throw StateError('document create failed');
      }
      final DocumentRow doc = dRes.value;
      completed.add(
        const DbSelfTestStep(name: 'insertDocumentAndPages', passed: true),
      );

      currentStep = 'createAndAssignTag';
      final DbWriteResult<TagRow> tRes = await tags.create(
        name: '__selftest_tag',
        colorKey: 'amber',
      );
      if (tRes is! DbWriteOk<TagRow>) {
        throw StateError('tag create failed');
      }
      final TagRow tag = tRes.value;
      await tags.assign(<String>[doc.id], tag.id);
      completed.add(
        const DbSelfTestStep(name: 'createAndAssignTag', passed: true),
      );

      currentStep = 'readAndVerify';
      final FolderRow? fRead = await folders.getById(folder.id);
      final DocumentRow? dRead = await docs.getById(doc.id);
      final List<PageRow> pRead = await pages.listForDocument(doc.id);
      final Map<String, List<String>> tagMap =
          await tags.tagIdsForDocuments(<String>[doc.id]);
      if (fRead == null ||
          dRead == null ||
          pRead.length != 2 ||
          !(tagMap[doc.id]?.contains(tag.id) ?? false)) {
        throw StateError('read verification mismatch');
      }
      completed.add(const DbSelfTestStep(name: 'readAndVerify', passed: true));

      currentStep = 'softDelete';
      await folders.softDelete(folder.id, nowMs: clockNow);
      completed.add(const DbSelfTestStep(name: 'softDelete', passed: true));

      currentStep = 'restore';
      final FolderRestoreOutcome restoreOut = await folders.restore(folder.id);
      if (restoreOut is! FolderRestoreOk ||
          !restoreOut.restoredDocumentIds.contains(doc.id)) {
        throw StateError('restore mismatch');
      }
      completed.add(const DbSelfTestStep(name: 'restore', passed: true));

      currentStep = 'purge';
      await trash.softDeleteDocuments(<String>[doc.id], nowMs: clockNow);
      final TrashPurgeOutcome purgeOut = await trash.purgeExpired(
        clockNow + (AppLimits.trashRetentionDays * Duration.millisecondsPerDay),
      );
      if (!purgeOut.deletedDocumentIds.contains(doc.id) ||
          !purgeOut.relativeFilePaths.contains(p0) ||
          !purgeOut.relativeFilePaths.contains(p1)) {
        throw StateError('purge mismatch');
      }
      completed.add(const DbSelfTestStep(name: 'purge', passed: true));

      currentStep = 'appSettings';
      await db.into(db.appSettingsTable).insert(
        AppSettingsTableCompanion.insert(
          key: 'selftest.sample',
          value: 'initial',
          updatedAtMs: nextNow(),
        ),
      );
      final AppSettingRow? insertedSetting =
          await (db.select(db.appSettingsTable)
                ..where(($AppSettingsTableTable t) => t.key.equals('selftest.sample')))
              .getSingleOrNull();
      if (insertedSetting?.value != 'initial') {
        throw StateError('appSettings insert/read mismatch');
      }
      await (db.update(db.appSettingsTable)
            ..where(($AppSettingsTableTable t) => t.key.equals('selftest.sample')))
          .write(
            AppSettingsTableCompanion(
              value: const Value<String>('updated'),
              updatedAtMs: Value<int>(nextNow()),
            ),
          );
      final AppSettingRow? updatedSetting =
          await (db.select(db.appSettingsTable)
                ..where(($AppSettingsTableTable t) => t.key.equals('selftest.sample')))
              .getSingleOrNull();
      if (updatedSetting?.value != 'updated') {
        throw StateError('appSettings update mismatch');
      }
      await (db.delete(db.appSettingsTable)
            ..where(($AppSettingsTableTable t) => t.key.equals('selftest.sample')))
          .go();
      completed.add(const DbSelfTestStep(name: 'appSettings', passed: true));

      throw const _SelfTestRollback();
    });
  } on _SelfTestRollback {
    // Expected rollback preserving database state cleanly.
  } catch (_) {
    failedStep = currentStep;
    completed.add(DbSelfTestStep(name: currentStep, passed: false));
  }

  return DbSelfTestReport(
    schemaVersion: db.schemaVersion,
    steps: completed,
    failedStep: failedStep,
  );
}
