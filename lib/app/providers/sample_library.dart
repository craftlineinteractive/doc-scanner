import 'dart:typed_data';

import '../../core/database/app_database.dart';
import '../../core/database/database_models.dart';
import '../../core/errors/app_failure.dart';
import '../../core/logging/app_logger.dart';
import '../../core/storage/page_image_store.dart';
import '../../core/storage/vault.dart';
import '../../core/theme/folder_style_tokens.dart';

/// Gives a new installation the folder "Personal" with one example page.
///
/// It happens once: the mark is written in the same transaction as the rows.
/// Older libraries get the mark when they are upgraded.
Future<void> addSampleLibraryOnce({
  required AppDatabase db,
  required Future<Vault> Function() vault,
  required Future<Uint8List> Function() page,
}) async {
  final String docId = db.idGenerator.nextId();
  final String pageId = db.idGenerator.nextId();
  Vault? files;
  try {
    if (await db.settingsDao.get(kSampleLibraryDoneKey) != null) return;
    if (await _isEmpty(db)) {
      final Uint8List jpeg = await page();
      files = await vault();
      final PageImageStore store = PageImageStore(files);
      final NewPageInput row = NewPageInput(
        originalRelPath: await store.saveOriginal(docId, pageId, jpeg),
        processedRelPath: await store.saveProcessed(docId, pageId, jpeg),
        widthPx: 1240,
        heightPx: 1754,
        sizeBytes: jpeg.length * 2,
      );
      await db.transaction(() async {
        final DbWriteResult<FolderRow> folder = await db.foldersDao.create(
          name: 'Personal',
          colorKey: FolderStyleTokens.colorKeys.first,
          iconKey: 'person',
        );
        final DbWriteResult<DocumentRow> document = await db.documentsDao
            .createWithPages(
              id: docId,
              title: 'Sample document',
              folderId: (folder as DbWriteOk<FolderRow>).value.id,
              pages: <NewPageInput>[row],
            );
        if (document is! DbWriteOk<DocumentRow>) {
          throw const AppException(AppFailure.invalidData());
        }
        await db.settingsDao.set(kSampleLibraryDoneKey, 'true');
      });
    } else {
      await db.settingsDao.set(kSampleLibraryDoneKey, 'true');
    }
  } on Object catch (error, stack) {
    // Tried again with the next start.
    AppLogger.instance.w('The sample page was not added', <String, Object?>{
      'failure': userMessage(failureFromError(error, stack)).code,
    });
    try {
      await files?.deleteDocumentDir(docId);
    } on Object {
      // Goes with the regular clean-up of the storage.
    }
  }
}

/// Counts the Trash as well: whoever deleted something is not new.
Future<bool> _isEmpty(AppDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM documents) + '
        '(SELECT COUNT(*) FROM folders) AS n',
      )
      .getSingle();
  return rows.read<int>('n') == 0;
}
