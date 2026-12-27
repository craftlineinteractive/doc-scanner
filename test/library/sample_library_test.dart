import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/app/providers/sample_library.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/features/settings/data/database_settings_store.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';

void main() {
  late TempDirScope temp;
  late AppDatabase db;
  late Vault vault;
  final Uint8List jpeg = File('assets/images/sample_page.jpg').readAsBytesSync();

  setUp(() async {
    temp = await TempDirScope.create(prefix: 'sample_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    vault = Vault(directories: dirs, freeSpaceSource: const UnknownFreeSpace());
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
  });
  tearDown(() async {
    await db.close();
    await temp.dispose();
  });

  Future<void> start({bool fails = false}) => addSampleLibraryOnce(
    db: db,
    vault: () async => vault,
    page: () async => fails ? throw const FileSystemException() : jpeg,
  );

  test('a new installation gets Personal with one real page, once', () async {
    await start();
    final FolderRow folder = (await db.foldersDao.listActive()).single;
    expect((folder.name, folder.parentId), ('Personal', null));
    final DocumentRow doc = (await db.documentsDao.listActive()).single;
    expect((doc.folderId, doc.pageCount), (folder.id, 1));
    final PageRow page = (await db.pagesDao.listForDocument(doc.id)).single;
    expect(await vault.readBytes(page.originalRelPath), jpeg);
    expect(await vault.exists(page.processedRelPath!), isTrue);

    await start();
    expect(await db.documentsDao.listActive(), hasLength(1));
  });

  test('deleted or renamed is final, also after Reset Settings', () async {
    await start();
    final String id = (await db.foldersDao.listActive()).single.id;
    await db.foldersDao.softDelete(id);
    await db.trashDao.emptyTrashAll();
    await DatabaseSettingsStore(
      db: db,
      writeQueue: SerialWriteQueue(),
    ).resetExcept(<String>{SettingKeys.firstRunOnboardingDone});
    await start();
    expect(await db.foldersDao.listActive(), isEmpty);
    expect(await db.documentsDao.listActive(), isEmpty);
  });

  test('a library with something in it is left alone', () async {
    await db.foldersDao.create(name: 'Mine', colorKey: 'rose', iconKey: 'home');
    await start();
    expect((await db.foldersDao.listActive()).single.name, 'Mine');
    expect(await db.settingsDao.get(kSampleLibraryDoneKey), 'true');
  });

  test('a failure leaves nothing and is tried again', () async {
    await start(fails: true);
    expect(await db.foldersDao.listActive(), isEmpty);
    expect(await db.settingsDao.get(kSampleLibraryDoneKey), isNull);
    await start();
    expect(await db.documentsDao.listActive(), hasLength(1));
  });
}
