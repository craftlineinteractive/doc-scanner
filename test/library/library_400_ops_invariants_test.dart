import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/dev/library/library_selftest.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/tags/data/database_tags_repository.dart';
import 'package:docscanner/features/tags/domain/tag.dart';
import 'package:docscanner/features/tags/domain/tag_rules.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFree implements FreeSpaceSource {
  const _UnlimitedFree();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

void main() {
  test('400-op deterministic random library+tags+trash sequence passes all 13 invariants every 20 ops', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_400_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final Random rng = Random(202612);
    final IdGenerator ids = IdGenerator(rng);
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    DateTime now = DateTime(2026, 4, 1);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    final SerialWriteQueue queue = SerialWriteQueue();
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      writeQueue: queue,
      clock: () => now,
      idGenerator: ids,
    );
    final DatabaseTagsRepository tagsRepo = DatabaseTagsRepository(db: db, writeQueue: queue, clock: () => now);
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(db: db, vault: vault, writeQueue: queue, clock: () => now);
    addTearDown(() async {
      await trashRepo.dispose();
      await tagsRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final Uint8List jpg = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xD9]);
    for (int step = 1; step <= 400; step++) {
      now = now.add(const Duration(minutes: 5));
      final int op = rng.nextInt(12);
      final folders = await libRepo.listFolders();
      final docs = await libRepo.listDocuments();
      final tags = await tagsRepo.listTags();
      final trashed = await trashRepo.watchTrashedItems().first;

      try {
        switch (op) {
          case 0: // Create folder
            await libRepo.createFolder(name: 'F_${step}_${rng.nextInt(999)}', categoryColorKey: 'indigo', iconKey: 'folder');
          case 1: // Create doc with vault file
            final String dId = ids.nextId();
            final String rel = VaultLayout.pageOriginal(dId, ids.nextId());
            await vault.writeBytes(rel, jpg);
            await libRepo.createDocumentFromPageFiles(
              id: dId,
              title: 'D_${step}_${rng.nextInt(9999)}',
              folderId: folders.isNotEmpty && rng.nextBool() ? folders[rng.nextInt(folders.length)].id : null,
              pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
            );
          case 2: // Create tag (up to 30)
            await tagsRepo.createTag(name: 'T_${step}_${rng.nextInt(999)}', colorKey: 'teal');
          case 3: // Assign/unassign tag
            if (docs.isNotEmpty && tags.isNotEmpty) {
              final doc = docs[rng.nextInt(docs.length)];
              final tag = tags[rng.nextInt(tags.length)];
              await libRepo.assignTagsAsync(<String>{doc.id}, <String, TriChoice>{
                tag.id: rng.nextBool() ? TriChoice.all : TriChoice.none,
              });
            }
          case 4: // Delete & maybe undo tag
            if (tags.isNotEmpty) {
              final Tag target = tags[rng.nextInt(tags.length)];
              final del = await tagsRepo.deleteTag(target.id);
              if (rng.nextBool()) {
                await tagsRepo.restoreTag(
                  id: target.id,
                  name: target.name,
                  colorKey: target.colorKey,
                  createdAtMs: target.createdAtMs ?? now.millisecondsSinceEpoch,
                  documentIds: del.documentIds,
                );
              }
            }
          case 5: // Toggle favourite
            if (docs.isNotEmpty) {
              await libRepo.toggleFavourite(<String>{docs[rng.nextInt(docs.length)].id});
            }
          case 6: // Duplicate
            if (docs.isNotEmpty) {
              await libRepo.duplicateDocuments(<String>{docs[rng.nextInt(docs.length)].id});
            }
          case 7: // Merge 2 docs
            if (docs.length >= 2) {
              await libRepo.mergeDocuments(
                <String>[docs[0].id, docs[1].id],
                name: 'Merged_$step',
                keepOriginals: rng.nextBool(),
              );
            }
          case 8: // Soft-delete folder or doc
            if (docs.isNotEmpty && rng.nextBool()) {
              await libRepo.softDeleteDocuments(<String>{docs[rng.nextInt(docs.length)].id});
            } else if (folders.isNotEmpty) {
              await libRepo.softDeleteFolder(folders[rng.nextInt(folders.length)].id);
            }
          case 9: // Restore from Trash
            if (trashed.isNotEmpty) {
              await trashRepo.restoreItem(trashed[rng.nextInt(trashed.length)]);
            }
          case 10: // Hard delete one trashed item
            if (trashed.isNotEmpty) {
              await trashRepo.hardDeleteItems(<TrashItem>[trashed[rng.nextInt(trashed.length)]]);
            }
          case 11: // Purge batch after jumping forward cleanly
            await trashRepo.purgeExpiredBatch(nowMs: now.millisecondsSinceEpoch, batchSize: 25);
        }
      } on AppException {
        // Expected domain rejections (limits, duplicate names) are valid no-ops.
      }

      if (step % 20 == 0) {
        final LibraryInvariantReport report = await runLibraryInvariants(db, vault);
        expect(
          report.passed,
          isTrue,
          reason: 'Invariant failure at op $step (op=$op):\n${report.violations.join('\n')}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
