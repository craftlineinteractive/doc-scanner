import 'dart:io';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/models/page_edits.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated_migrations/schema.dart';
import '../support/temp_dir_scope.dart';

void main() {
  late SchemaVerifier verifier;
  late TempDirScope tempDir;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    verifier = SchemaVerifier(GeneratedHelper());
  });
  setUp(() async => tempDir = await TempDirScope.create(prefix: 'doc_db_mig3_'));
  tearDown(() => tempDir.dispose());

  test('version 2 upgrades to version 3', () async {
    final AppDatabase db = AppDatabase(await verifier.startAt(2));
    await verifier.migrateAndValidate(db, kAppSchemaVersion);
    await db.close();
  });

  test('a real version 2 file keeps every page; edits are stored, copied and read back', () async {
    final File file = tempDir.file('real_v2.sqlite');
    final v2 = await verifier.schemaAt(2);
    final List<String> ddl = v2.rawDatabase
        .select("SELECT sql FROM sqlite_master WHERE type IN ('table','index') AND sql IS NOT NULL")
        .map((Row r) => r['sql'] as String)
        .toList();
    v2.close();
    final Database raw = sqlite3.open(file.path);
    for (final String sql in ddl) {
      raw.execute(sql);
    }
    raw.execute('PRAGMA user_version = 2;');
    raw.execute("INSERT INTO documents (id, title, title_key, page_count, size_bytes, is_favorite, is_locked, created_at_ms, modified_at_ms) VALUES ('d1', 'Deed', 'deed', 2, 30, 0, 0, 1, 1)");
    raw.execute("INSERT INTO pages (id, document_id, page_index, original_rel_path, width_px, height_px, size_bytes, rotation_quarter_turns, filter_key, created_at_ms) VALUES ('p1', 'd1', 0, 'docs/d1/p1.jpg', 800, 1200, 10, 3, 'bw', 1), ('p2', 'd1', 1, 'docs/d1/p2.jpg', 600, 900, 20, 0, 'original', 1)");
    raw.close();

    final AppDatabase db = DatabaseOpener.openFileInBackground(file);
    addTearDown(db.close);
    final List<PageRow> before = await db.pagesDao.listForDocument('d1');
    expect(before.map((PageRow p) => p.id), <String>['p1', 'p2']);
    expect((before[0].rotationQuarterTurns, before[0].filterKey, before[0].originalRelPath, before[0].widthPx), (3, 'bw', 'docs/d1/p1.jpg', 800));
    for (final PageRow p in before) {
      expect((p.cropCorners, p.cropShapeKey, p.contentDegrees, p.isFlipped, p.filterStrength), (null, null, null, false, 1.0));
    }

    const PageEdits edits = PageEdits(
      corners: <({double x, double y})>[(x: 0.1, y: 0.05), (x: 0.912345, y: 0.07), (x: 0.95, y: 0.98), (x: 0.02, y: 0.9)],
      shapeKey: 'a4', degrees: -1.25, isFlipped: true, filterStrength: 0.4, //
    );
    await db.pagesDao.setEdits('p1', quarterTurns: 1, filterKey: 'vivid_light', edits: edits);
    final DbWriteResult<DocumentRow> made = await db.documentsDao.createWithPages(
      title: 'Copy',
      pages: <NewPageInput>[NewPageInput(originalRelPath: VaultLayout.pageOriginal('0' * 31 + '1', '0' * 31 + '2'), edits: edits)],
    );
    final String copyId = (made as DbWriteOk<DocumentRow>).value.id;
    await db.close();

    final AppDatabase again = DatabaseOpener.openFileInBackground(file);
    addTearDown(again.close);
    for (final PageRow p in <PageRow>[
      (await again.pagesDao.listForDocument('d1')).first,
      (await again.pagesDao.listForDocument(copyId)).single,
    ]) {
      expect(PageEdits.parseCorners(p.cropCorners), edits.corners);
      expect((p.cropShapeKey, p.contentDegrees, p.isFlipped, p.filterStrength), ('a4', -1.25, true, 0.4));
    }
    final PageRow second = (await again.pagesDao.listForDocument('d1')).last;
    expect((second.cropCorners, second.filterStrength), (null, 1.0), reason: 'the other page is left alone');
    await expectLater(
      again.pagesDao.setEdits('p1', quarterTurns: 0, filterKey: 'bw', edits: const PageEdits(filterStrength: 1.5)),
      throwsA(anything),
      reason: 'the strength stays between 0 and 1',
    );
    expect((await again.pagesDao.listForDocument('d1')).first.filterKey, 'vivid_light', reason: 'nothing of a refused change is kept');
    await again.close();
  });

  test('the opener accepts exactly the version of the app', () async {
    final AppDatabase db = AppDatabase(await verifier.startAt(3));
    expect(db.schemaVersion, kAppSchemaVersion);
    await db.close();
  });

  test('unusable corners count as the whole photo', () {
    for (final String? bad in <String?>[null, '', '1 2 3', 'a b c d e f g h', '0 0 1 0 1 1 0 NaN', '0 0 9 0 1 1 0 1']) {
      expect(PageEdits.parseCorners(bad), isNull, reason: '$bad');
    }
  });
}
