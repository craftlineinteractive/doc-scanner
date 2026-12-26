import 'package:docscanner/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    await db.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedBasic({
    String folderId = 'f1',
    String docId = 'd1',
    String tagId = 't1',
  }) async {
    await db.customStatement(
      'INSERT INTO folders (id, name, name_key, color_key, icon_key, created_at_ms, modified_at_ms) '
      "VALUES ('$folderId', 'Folder', 'folder', 'indigo', 'folder', 10, 10)",
    );
    await db.customStatement(
      'INSERT INTO documents (id, title, title_key, folder_id, created_at_ms, modified_at_ms) '
      "VALUES ('$docId', 'Doc', 'doc', '$folderId', 10, 10)",
    );
    await db.customStatement(
      'INSERT INTO pages (id, document_id, page_index, original_rel_path, width_px, height_px, size_bytes, created_at_ms) '
      "VALUES ('p1', '$docId', 0, 'p1.jpg', 100, 100, 10, 10)",
    );
    await db.customStatement(
      'INSERT INTO tags (id, name, name_key, color_key, created_at_ms) '
      "VALUES ('$tagId', 'Tag', 'tag', 'amber', 10)",
    );
    await db.customStatement(
      "INSERT INTO document_tags (document_id, tag_id) VALUES ('$docId', '$tagId')",
    );
  }

  test('foreign keys reject missing folder and cascades behave as specified', () async {
    await expectLater(
      () => db.customStatement(
        'INSERT INTO documents (id, title, title_key, folder_id, created_at_ms, modified_at_ms) '
        "VALUES ('bad', 'Bad', 'bad', 'missing_folder', 1, 1)",
      ),
      throwsA(isA<SqliteException>()),
    );

    await seedBasic();

    // Deleting folder row sets documents.folder_id to NULL (does not delete doc).
    await db.customStatement("DELETE FROM folders WHERE id = 'f1'");
    final docRow = await db
        .customSelect("SELECT folder_id FROM documents WHERE id = 'd1'")
        .getSingle();
    expect(docRow.data['folder_id'], isNull);

    // Deleting tag cascades document_tags.
    await db.customStatement("DELETE FROM tags WHERE id = 't1'");
    expect(
      (await db.customSelect('SELECT * FROM document_tags').get()),
      isEmpty,
    );

    // Re-link new tag and delete document -> cascades pages & document_tags.
    await db.customStatement(
      "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) VALUES ('t2', 'T2', 't2', 'sky', 10)",
    );
    await db.customStatement(
      "INSERT INTO document_tags (document_id, tag_id) VALUES ('d1', 't2')",
    );
    await db.customStatement("DELETE FROM documents WHERE id = 'd1'");
    expect((await db.customSelect('SELECT * FROM pages').get()), isEmpty);
    expect(
      (await db.customSelect('SELECT * FROM document_tags').get()),
      isEmpty,
    );
  });

  test('unique (document_id, page_index) and CHECK constraints reject bad data', () async {
    await seedBasic();

    // Duplicate (document_id, page_index) fails UNIQUE.
    await expectLater(
      () => db.customStatement(
        'INSERT INTO pages (id, document_id, page_index, original_rel_path, width_px, height_px, size_bytes, created_at_ms) '
        "VALUES ('p2', 'd1', 0, 'p2.jpg', 100, 100, 10, 10)",
      ),
      throwsA(isA<SqliteException>()),
    );

    // Negative pageCount fails CHECK.
    await expectLater(
      () => db.customStatement(
        'INSERT INTO documents (id, title, title_key, page_count, created_at_ms, modified_at_ms) '
        "VALUES ('neg_pc', 'Neg', 'neg', -1, 1, 1)",
      ),
      throwsA(isA<SqliteException>()),
    );

    // Rotation 4 fails CHECK (0..3).
    await expectLater(
      () => db.customStatement(
        "UPDATE pages SET rotation_quarter_turns = 4 WHERE id = 'p1'",
      ),
      throwsA(isA<SqliteException>()),
    );

    // Negative page sizeBytes fails CHECK.
    await expectLater(
      () => db.customStatement(
        "UPDATE pages SET size_bytes = -5 WHERE id = 'p1'",
      ),
      throwsA(isA<SqliteException>()),
    );

    // Empty/whitespace names fail CHECK.
    await expectLater(
      () => db.customStatement(
        "INSERT INTO folders (id, name, name_key, color_key, icon_key, created_at_ms, modified_at_ms) VALUES ('badf', '   ', 'x', 'indigo', 'folder', 1, 1)",
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      () => db.customStatement(
        "INSERT INTO documents (id, title, title_key, created_at_ms, modified_at_ms) VALUES ('badd', ' ', 'x', 1, 1)",
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      () => db.customStatement(
        "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) VALUES ('badt', '', '', 'amber', 1)",
      ),
      throwsA(isA<SqliteException>()),
    );
  });
}
