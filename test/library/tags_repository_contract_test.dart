import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/tags/data/database_tags_repository.dart';
import 'package:docscanner/features/tags/domain/persistent_tags_repository.dart';
import 'package:docscanner/features/tags/domain/tag.dart';
import 'package:docscanner/features/tags/domain/tag_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

void _runContract(
  String name,
  Future<({PersistentTagsRepository repo, Future<void> Function() dispose})>
  Function()
  factory,
) {
  group('$name Tags Contract', () {
    test('create, list, update, delete, and restore preserve state & order', () async {
      final env = await factory();
      addTearDown(env.dispose);

      final Tag t1 = await env.repo.createTag(name: 'Tax', colorKey: 'indigo');
      final Tag t2 = await env.repo.createTag(name: 'Bills', colorKey: 'teal');
      expect((await env.repo.listTags()).map((e) => e.name), containsAll(<String>['Tax', 'Bills']));

      final Tag updated = await env.repo.updateTag(t1.id, name: 'Tax 2026', colorKey: 'rose');
      expect(updated.name, 'Tax 2026');
      expect(updated.colorKey, 'rose');

      final del = await env.repo.deleteTag(t2.id);
      expect(del.deletedCount, 1);
      expect((await env.repo.listTags()).any((t) => t.id == t2.id), isFalse);

      await env.repo.restoreTag(
        id: t2.id,
        name: t2.name,
        colorKey: t2.colorKey,
        createdAtMs: t2.createdAtMs ?? 5000,
        documentIds: del.documentIds,
      );
      expect((await env.repo.listTags()).any((t) => t.id == t2.id), isTrue);
    });
  });
}

void main() {
  _runContract('InMemoryTagsStoreRepository', () async {
    final InMemoryTagsStoreRepository repo = InMemoryTagsStoreRepository();
    return (repo: repo, dispose: repo.dispose);
  });

  _runContract('DatabaseTagsRepository', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: IdGenerator());
    final DatabaseTagsRepository repo = DatabaseTagsRepository(db: db);
    return (
      repo: repo,
      dispose: () async {
        await repo.dispose();
        await db.close();
      },
    );
  });

  test('DatabaseTagsRepository rejects duplicate names and >30 tags inside SQLite transactions', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: IdGenerator());
    final DatabaseTagsRepository repo = DatabaseTagsRepository(db: db);
    addTearDown(() async {
      await repo.dispose();
      await db.close();
    });

    for (int i = 1; i <= TagLimits.maxTags; i++) {
      await repo.createTag(name: 'Tag ${i.toString().padLeft(2, '0')}', colorKey: 'blue');
    }
    await expectLater(
      repo.createTag(name: 'Tag 31', colorKey: 'red'),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      repo.updateTag((await repo.listTags()).last.id, name: '  tag 01  ', colorKey: 'blue'),
      throwsA(isA<AppException>()),
    );
  });
}
