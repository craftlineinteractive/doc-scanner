import 'dart:async';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/tags_dao_helper.dart';
import '../../../core/database/database_models.dart';
import '../../../core/database/page_row_edits.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/storage/vault.dart';
import '../../../core/storage/vault_layout.dart';
import '../../../core/theme/folder_style_tokens.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/name_validator.dart';
import '../../../core/utils/serial_write_queue.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../import_export/domain/import_rules.dart';
import '../../tags/domain/tag_rules.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/library_repository.dart';
import '../domain/library_types.dart';
import '../domain/sort_option.dart';
import 'database_library_ops.dart';
import '../domain/home_documents.dart';

/// Persistent Drift + [Vault] implementation of [LibraryRepository].
///
/// Logs counts and failure codes only — never logs names, titles, paths, or IDs.
class DatabaseLibraryRepository implements LibraryRepository {
  DatabaseLibraryRepository({
    required AppDatabase db,
    Vault? vault,
    Future<Vault> Function()? vaultResolver,
    SerialWriteQueue? writeQueue,
    AppClock? clock,
    IdGenerator? idGenerator,
    Duration perFileDelay = Duration.zero,
    Duration Function()? perFileDelayReader,
  }) : assert(vault != null || vaultResolver != null),
       _db = db,
       _vault = vault,
       _vaultResolver = vaultResolver,
       _queue = writeQueue ?? SerialWriteQueue(),
       _clock = clock ?? DateTime.now,
       _ids = idGenerator ?? db.idGenerator {
    _ops = DatabaseLibraryOps(
      db: _db,
      vault: _vault,
      vaultResolver: _vaultResolver,
      clock: _clock,
      ids: _ids,
      perFileDelay: perFileDelay,
      perFileDelayReader: perFileDelayReader,
    );
  }

  final AppDatabase _db;
  Vault? _vault;
  final Future<Vault> Function()? _vaultResolver;
  final SerialWriteQueue _queue;
  final AppClock _clock;
  final IdGenerator _ids;
  late final DatabaseLibraryOps _ops;

  Future<Vault> _resolveVault() async => _vault ??= await _vaultResolver!();

  _DbUndoAction? _lastUndo;
  bool _disposed = false;

  @override
  bool get runsHeavyOpsAsync => true;

  int _nowMs() => _clock().millisecondsSinceEpoch;

  ScanFolder _mapFolder(FolderRow row, int itemCount) {
    return ScanFolder(
      id: row.id,
      name: row.name,
      itemCount: itemCount,
      lastModified: DateTime.fromMillisecondsSinceEpoch(row.modifiedAtMs),
      categoryColorKey: row.colorKey,
      icon: FolderStyleTokens.iconForKey(row.iconKey),
      parentId: row.parentId,
    );
  }

  /// Counts what a folder shows when it is opened: documents and folders.
  List<ScanFolder> _mapFolders(List<FolderRow> rows, Map<String, int> docs) {
    final Map<String, int> counts = <String, int>{...docs};
    for (final FolderRow f in rows) {
      final String? parent = f.parentId;
      if (parent != null) counts[parent] = (counts[parent] ?? 0) + 1;
    }
    return <ScanFolder>[
      for (final FolderRow f in rows) _mapFolder(f, counts[f.id] ?? 0),
    ];
  }

  ScanDocument _mapDocument(
    DocumentRow row, [
    Set<String> tagIds = const <String>{},
  ]) {
    final MockDocumentVariant variant = MockDocumentVariant
        .values[row.id.hashCode.abs() % MockDocumentVariant.values.length];
    return ScanDocument(
      id: row.id,
      title: row.title,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(row.modifiedAtMs),
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMs),
      lastOpenedAt: row.lastOpenedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.lastOpenedAtMs!),
      syncedAt: row.syncedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.syncedAtMs!),
      pageCount: row.pageCount,
      sizeMb: row.sizeBytes / (1024.0 * 1024.0),
      sizeBytesExact: row.sizeBytes,
      thumbnailVariant: variant,
      isFavorite: row.isFavorite,
      isLocked: row.isLocked,
      isSynced: row.syncedAtMs != null,
      folderId: row.folderId,
      tagIds: Set<String>.unmodifiable(tagIds),
    );
  }

  LibraryPageRecord _mapPage(PageRow row) {
    return LibraryPageRecord(
      id: row.id,
      documentId: row.documentId,
      pageIndex: row.pageIndex,
      originalRelPath: row.originalRelPath,
      processedRelPath: row.processedRelPath,
      thumbRelPath: row.thumbRelPath,
      widthPx: row.widthPx,
      heightPx: row.heightPx,
      sizeBytes: row.sizeBytes,
      rotationQuarterTurns: row.rotationQuarterTurns,
      filterKey: row.filterKey,
      edits: pageEditsOf(row),
      createdAtMs: row.createdAtMs,
    );
  }

  Future<T> _runWrite<T>(String op, Future<T> Function() action) =>
      _queue.run(op, () => _runSafe(op, action));

  Future<List<ScanDocument>> _hydrateDocuments(List<DocumentRow> rows) async {
    if (rows.isEmpty) return const <ScanDocument>[];
    final Map<String, List<String>> tagsByDoc = await _db.tagsDao
        .tagIdsForDocuments(rows.map((DocumentRow r) => r.id).toList());
    return rows
        .map(
          (DocumentRow r) => _mapDocument(
            r,
            (tagsByDoc[r.id] ?? const <String>[]).toSet(),
          ),
        )
        .toList();
  }

  Future<T> _runSafe<T>(String op, Future<T> Function() action) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        return await action();
      } catch (error, stackTrace) {
        if (error is AppException) rethrow;
        final AppFailure failure = failureFromError(error, stackTrace);
        if (attempt == 0 && failure is TimeoutFailure) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          continue;
        }
        AppLogger.instance.w('Library DB operation failed', <String, Object?>{
          'op': op,
          'attempt': attempt + 1,
          'failure': userMessage(failure).code,
        });
        throw AppException(failure);
      }
    }
    throw const AppException(AppFailure.unknown());
  }

  Never _throwWriteFailure<T>(
    DbWriteResult<T> result, {
    required String duplicateMessage,
  }) {
    switch (result) {
      case DbWriteOk<T>():
        throw StateError('Expected failure result');
      case DbWriteDuplicateName<T>():
        throw AppException(AppFailure.validation(duplicateMessage));
      case DbWriteNotFound<T>():
        throw const AppException(AppFailure.notFound());
      case DbWriteInvalid<T>(:final String reason):
        throw AppException(AppFailure.validation(reason));
    }
  }

  // ---------------------------------------------------------------------------
  // Streams & Reads
  // ---------------------------------------------------------------------------

  @override
  Stream<List<ScanFolder>> watchFolders() {
    late StreamController<List<ScanFolder>> controller;
    StreamSubscription<List<FolderRow>>? foldersSub;
    StreamSubscription<Map<String, int>>? countsSub;
    List<FolderRow>? latestFolders;
    Map<String, int>? latestCounts;

    void emitIfReady() {
      if (controller.isClosed || _disposed) return;
      if (latestFolders == null || latestCounts == null) return;
      controller.add(_mapFolders(latestFolders!, latestCounts!));
    }

    controller = StreamController<List<ScanFolder>>.broadcast(
      onListen: () {
        foldersSub = _db.foldersDao.watchActive().listen(
          (List<FolderRow> rows) {
            latestFolders = rows;
            emitIfReady();
          },
          onError: controller.addError,
        );
        countsSub = _db.foldersDao.watchItemCounts().listen(
          (Map<String, int> counts) {
            latestCounts = counts;
            emitIfReady();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await foldersSub?.cancel();
        await countsSub?.cancel();
        foldersSub = null;
        countsSub = null;
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<ScanDocument>> watchDocuments() {
    late StreamController<List<ScanDocument>> controller;
    StreamSubscription<List<DocumentRow>>? docsSub;
    StreamSubscription<List<TagLinkPair>>? linksSub;
    List<DocumentRow>? latestRows;
    Map<String, Set<String>>? latestTagsByDoc;

    void emitIfReady() {
      if (controller.isClosed ||
          _disposed ||
          latestRows == null ||
          latestTagsByDoc == null) {
        return;
      }
      controller.add(
        latestRows!
            .map(
              (DocumentRow row) => _mapDocument(
                row,
                latestTagsByDoc![row.id] ?? const <String>{},
              ),
            )
            .toList(),
      );
    }

    controller = StreamController<List<ScanDocument>>.broadcast(
      onListen: () {
        docsSub = _db.documentsDao.watchActive().listen(
          (List<DocumentRow> rows) {
            latestRows = rows;
            emitIfReady();
          },
          onError: controller.addError,
        );
        linksSub = _db.tagsDao.watchAllLinks().listen(
          (List<TagLinkPair> links) {
            final Map<String, Set<String>> map = <String, Set<String>>{};
            for (final TagLinkPair link in links) {
              map.putIfAbsent(link.documentId, () => <String>{}).add(link.tagId);
            }
            latestTagsByDoc = map;
            emitIfReady();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await docsSub?.cancel();
        await linksSub?.cancel();
        docsSub = null;
        linksSub = null;
      },
    );
    return controller.stream;
  }

  @override
  Stream<HomeDocumentsPage> watchHomeDocuments(HomeDocumentsQuery query) {
    late StreamController<HomeDocumentsPage> controller;
    StreamSubscription<void>? changes;
    bool reading = false;
    bool changedMeanwhile = false;

    Future<void> read() async {
      if (reading) {
        changedMeanwhile = true;
        return;
      }
      reading = true;
      do {
        changedMeanwhile = false;
        try {
          final HomeDocumentsPage page = await _readHomeDocuments(query);
          if (!controller.isClosed) controller.add(page);
        } catch (error, stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }
      } while (changedMeanwhile && !controller.isClosed);
      reading = false;
    }

    controller = StreamController<HomeDocumentsPage>(
      onListen: () {
        changes = _db.documentsDao.watchDocumentChanges().listen(
          (_) => unawaited(read()),
        );
        unawaited(read());
      },
      onCancel: () async {
        await changes?.cancel();
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  Future<HomeDocumentsPage> _readHomeDocuments(HomeDocumentsQuery query) =>
      _runSafe('homeDocuments', () async {
        final (DocSortColumn sortBy, SortDirection direction) = _mapSortOption(
          query.sort,
        );
        final (List<DocumentRow> rows, int total) = await _db.documentsDao
            .listActiveWithCount(
              DocListQuery(
                folderFilter: query.tagId == null
                    ? const DocFolderFilter.rootOnly()
                    : const DocFolderFilter.all(),
                tagId: query.tagId,
                sortBy: sortBy,
                direction: direction,
                limit: query.limit,
              ),
            );
        return HomeDocumentsPage(
          documents: await _hydrateDocuments(rows),
          totalCount: total,
        );
      });

  @override
  Stream<int> watchTotalActiveSizeBytes() =>
      _db.documentsDao.watchTotalActiveSizeBytes();

  @override
  Stream<int> watchTotalTrashedSizeBytes() =>
      _db.documentsDao.watchTotalTrashedSizeBytes();

  @override
  Future<List<ScanFolder>> listFolders() => _runSafe('listFolders', () async {
    final List<FolderRow> rows = await _db.foldersDao.listActive();
    final Map<String, int> counts = await _db.foldersDao.itemCounts();
    return _mapFolders(rows, counts);
  });

  @override
  Future<ScanFolder?> getFolder(String folderId) async =>
      (await listFolders())
          .where((ScanFolder f) => f.id == folderId)
          .firstOrNull;

  @override
  Future<List<ScanDocument>> listDocuments({
    String? folderId,
    bool rootOnly = false,
    SortOption sortOption = SortOption.dateNewest,
    bool onlyFavourites = false,
    int? limit,
    int offset = 0,
  }) => _runSafe('listDocuments', () async {
    final (DocSortColumn sortBy, SortDirection dir) = _mapSortOption(
      sortOption,
    );
    final DocFolderFilter filter = rootOnly
        ? const DocFolderFilter.rootOnly()
        : (folderId != null
              ? DocFolderFilter.inFolder(folderId)
              : const DocFolderFilter.all());
    final List<DocumentRow> rows = await _db.documentsDao.listActive(
      DocListQuery(
        folderFilter: filter,
        sortBy: sortBy,
        direction: dir,
        onlyFavourites: onlyFavourites,
        limit: limit,
        offset: offset,
      ),
    );
    return _hydrateDocuments(rows);
  });

  (DocSortColumn, SortDirection) _mapSortOption(SortOption option) {
    return switch (option) {
      SortOption.dateNewest => (
        DocSortColumn.dateModified,
        SortDirection.desc,
      ),
      SortOption.dateOldest => (
        DocSortColumn.dateModified,
        SortDirection.asc,
      ),
      SortOption.nameAsc => (DocSortColumn.title, SortDirection.asc),
      SortOption.nameDesc => (DocSortColumn.title, SortDirection.desc),
      SortOption.sizeLargest => (DocSortColumn.sizeBytes, SortDirection.desc),
      SortOption.pagesMost => (DocSortColumn.pageCount, SortDirection.desc),
    };
  }

  @override
  Future<ScanDocument?> getDocument(String documentId) => _runSafe(
    'getDocument',
    () async {
      if (!VaultLayout.isValidHexId(documentId)) return null;
      final DocumentRow? row = await _db.documentsDao.getById(documentId);
      if (row == null || row.deletedAtMs != null) return null;
      final Map<String, List<String>> tagsMap = await _db.tagsDao
          .tagIdsForDocuments(<String>[row.id]);
      return _mapDocument(
        row,
        (tagsMap[row.id] ?? const <String>[]).toSet(),
      );
    },
  );

  @override
  Future<List<LibraryPageRecord>> listPages(String documentId) => _runSafe(
    'listPages',
    () async {
      if (!VaultLayout.isValidHexId(documentId)) {
        return const <LibraryPageRecord>[];
      }
      final List<PageRow> rows = await _db.pagesDao.listForDocument(documentId);
      return rows.map(_mapPage).toList();
    },
  );

  @override
  Future<int> totalActiveSizeBytes() =>
      _runSafe('totalActiveSizeBytes', _db.documentsDao.totalActiveSizeBytes);

  @override
  Future<int> totalTrashedSizeBytes() =>
      _runSafe('totalTrashedSizeBytes', _db.documentsDao.totalTrashedSizeBytes);

  // ---------------------------------------------------------------------------
  // Folder Mutations
  // ---------------------------------------------------------------------------

  @override
  Future<ScanFolder> createFolder({
    String? id,
    required String name,
    required String categoryColorKey,
    required String iconKey,
    String? parentId,
  }) => _runWrite('library.createFolder', () async {
    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    final DbWriteResult<FolderRow> res = await _db.foldersDao.create(
      id: id,
      name: validation.trimmed,
      colorKey: categoryColorKey,
      iconKey: iconKey,
      parentId: parentId,
      nowMs: _nowMs(),
    );
    switch (res) {
      case DbWriteOk<FolderRow>(:final FolderRow value):
        return _mapFolder(value, 0);
      default:
        _throwWriteFailure(
          res,
          duplicateMessage: 'A folder with this name already exists',
        );
    }
  });

  @override
  Future<void> renameFolder(String folderId, String newName) => _runWrite(
    'library.renameFolder',
    () async {
      final NameValidationResult validation = NameValidator.validateFolderName(
        newName,
      );
      if (!validation.isValid) {
        throw AppException(AppFailure.validation(validation.errorMessage!));
      }
      final DbWriteResult<FolderRow> res = await _db.foldersDao.rename(
        folderId,
        validation.trimmed,
        nowMs: _nowMs(),
      );
      if (res is! DbWriteOk<FolderRow>) {
        _throwWriteFailure(
          res,
          duplicateMessage: 'A folder with this name already exists',
        );
      }
    },
  );

  @override
  Future<void> updateFolderStyle(
    String folderId, {
    required String name,
    required String categoryColorKey,
    required String iconKey,
  }) => _runWrite('library.updateFolderStyle', () async {
    final NameValidationResult validation = NameValidator.validateFolderName(
      name,
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }
    final DbWriteResult<FolderRow> res = await _db.foldersDao.updateStyle(
      folderId,
      name: validation.trimmed,
      colorKey: categoryColorKey,
      iconKey: iconKey,
      nowMs: _nowMs(),
    );
    if (res is! DbWriteOk<FolderRow>) {
      _throwWriteFailure(
        res,
        duplicateMessage: 'A folder with this name already exists',
      );
    }
  });

  @override
  Future<void> moveFolder(String folderId, String? parentId) => _runWrite(
    'library.moveFolder',
    () async {
      final FolderRow? before = await _db.foldersDao.getById(folderId);
      final DbWriteResult<FolderRow> res = await _db.foldersDao.move(
        folderId,
        parentId,
        nowMs: _nowMs(),
      );
      if (res is! DbWriteOk<FolderRow>) {
        _throwWriteFailure(
          res,
          duplicateMessage: 'There is already a folder with this name',
        );
      }
      if (before != null) {
        _lastUndo = _UndoMoveFolder(folderId, before.parentId);
      }
    },
  );

  @override
  Future<int> softDeleteFolder(String folderId) => _runWrite(
    'library.softDeleteFolder',
    () async {
      final FolderRow? existing = VaultLayout.isValidHexId(folderId)
          ? await _db.foldersDao.getById(folderId)
          : null;
      if (existing == null || existing.deletedAtMs != null) return 0;
      final int removedCount = await _db.foldersDao.softDelete(
        folderId,
        nowMs: _nowMs(),
      );
      _lastUndo = _UndoDeleteFolder(folderId);
      AppLogger.instance.i('Folder moved to trash', <String, Object?>{
        'removedDocs': removedCount,
      });
      return removedCount;
    },
  );

  @override
  Future<LibraryRestoreResult> restoreFolder(String folderId) => _runWrite(
    'library.restoreFolder',
    () async {
      final FolderRestoreOutcome outcome = await _db.foldersDao.restore(
        folderId,
        nowMs: _nowMs(),
      );
      switch (outcome) {
        case FolderRestoreOk(:final List<String> restoredDocumentIds):
          return LibraryRestoreResult(
            restoredIds: <String>[folderId, ...restoredDocumentIds],
          );
        case FolderRestoreConflict():
          return const LibraryRestoreResult(
            restoredIds: <String>[],
            conflictMessage:
                'A folder with this name already exists. Rename or delete it first.',
          );
        case FolderRestoreNotFound():
          return const LibraryRestoreResult(restoredIds: <String>[]);
      }
    },
  );

  // ---------------------------------------------------------------------------
  // Document Mutations
  // ---------------------------------------------------------------------------

  @override
  Future<LibraryMoveResult> moveDocuments(
    Set<String> ids,
    String? targetFolderId,
  ) => _runWrite('library.moveDocuments', () async {
    if (ids.isEmpty) {
      return const LibraryMoveResult(
        movedIds: <String>[],
        skippedClashIds: <String>[],
      );
    }
    final Map<String, String?> previousFolders = <String, String?>{};
    for (final String id in ids) {
      final DocumentRow? row = await _db.documentsDao.getById(id);
      if (row != null && row.deletedAtMs == null) {
        previousFolders[id] = row.folderId;
      }
    }
    final MoveDocumentsOutcome out = await _db.documentsDao.move(
      ids.toList(),
      targetFolderId,
      nowMs: _nowMs(),
    );
    if (out.movedIds.isNotEmpty) {
      _lastUndo = _UndoMove(<String, String?>{
        for (final String id in out.movedIds)
          if (previousFolders.containsKey(id)) id: previousFolders[id],
      });
    }
    return LibraryMoveResult(
      movedIds: out.movedIds,
      skippedClashIds: out.skippedClashIds,
    );
  });

  @override
  Future<void> renameDocument(String documentId, String newTitle) => _runWrite(
    'library.renameDocument',
    () async {
      final NameValidationResult validation =
          NameValidator.validateDocumentName(newTitle);
      if (!validation.isValid) {
        throw AppException(AppFailure.validation(validation.errorMessage!));
      }
      final DbWriteResult<DocumentRow> res = await _db.documentsDao.rename(
        documentId,
        validation.trimmed,
        nowMs: _nowMs(),
      );
      if (res is! DbWriteOk<DocumentRow>) {
        _throwWriteFailure(
          res,
          duplicateMessage: 'A document with this name already exists in this folder',
        );
      }
    },
  );

  @override
  Future<bool> toggleFavourite(Set<String> ids) => _runWrite(
    'library.toggleFavourite',
    () async {
      if (ids.isEmpty) return false;
      final List<DocumentRow> activeTargets = <DocumentRow>[];
      for (final String id in ids) {
        final DocumentRow? row = await _db.documentsDao.getById(id);
        if (row != null && row.deletedAtMs == null) {
          activeTargets.add(row);
        }
      }
      if (activeTargets.isEmpty) return false;
      final bool nextVal = !activeTargets.every(
        (DocumentRow d) => d.isFavorite,
      );
      await _db.documentsDao.setFavourite(
        activeTargets.map((DocumentRow d) => d.id).toList(),
        nextVal,
        nowMs: _nowMs(),
      );
      return nextVal;
    },
  );

  @override
  Future<void> setLocked(Set<String> ids, bool locked) => _runWrite(
    'library.setLocked',
    () async {
      if (ids.isEmpty) return;
      final Map<String, bool> prev = <String, bool>{};
      for (final String id in ids) {
        final DocumentRow? row = await _db.documentsDao.getById(id);
        if (row != null && row.deletedAtMs == null) {
          prev[id] = row.isLocked;
        }
      }
      if (prev.isEmpty) return;
      await _db.documentsDao.setLocked(
        prev.keys.toList(),
        locked,
        nowMs: _nowMs(),
      );
      _lastUndo = _UndoLock(prev);
    },
  );

  @override
  Future<void> markOpened(String documentId) => _runWrite(
    'library.markOpened',
    () async {
    if (!VaultLayout.isValidHexId(documentId)) return;
    await _db.documentsDao.markOpened(documentId, nowMs: _nowMs());
  });

  @override
  Future<int> softDeleteDocuments(Set<String> ids) => _runWrite(
    'library.softDeleteDocuments',
    () async {
      if (ids.isEmpty) return 0;
      final List<String> idList = ids.toList();
      final int deleted = await _db.trashDao.softDeleteDocuments(
        idList,
        nowMs: _nowMs(),
      );
      if (deleted > 0) {
        _lastUndo = _UndoDeleteDocs(idList);
      }
      AppLogger.instance.i('Documents moved to trash', <String, Object?>{
        'count': deleted,
      });
      return deleted;
    },
  );

  @override
  Future<LibraryRestoreResult> restoreDocuments(Set<String> ids) => _runWrite(
    'library.restoreDocuments',
    () async {
      if (ids.isEmpty) {
        return const LibraryRestoreResult(restoredIds: <String>[]);
      }
      final TrashRestoreOutcome out = await _db.trashDao.restoreDocuments(
        ids.toList(),
        nowMs: _nowMs(),
      );
      return LibraryRestoreResult(
        restoredIds: out.restoredIds,
        restoredToRootIds: out.restoredToRootIds,
      );
    },
  );

  @override
  Future<ScanDocument> createDocumentFromPageFiles({
    String? id,
    required String title,
    String? folderId,
    required List<LibraryPageInput> pages,
    bool isFavorite = false,
    bool isLocked = false,
  }) => _runWrite('library.createDocumentFromPageFiles', () async {
    final NameValidationResult validation = NameValidator.validateDocumentName(
      title,
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }

    final List<NewPageInput> verifiedPages = await _verified(pages);

    final String docId = id ?? _ids.nextId();
    final DbWriteResult<DocumentRow> res = await _db.documentsDao
        .createWithPages(
          id: docId,
          title: validation.trimmed,
          folderId: folderId,
          pages: verifiedPages,
          isFavorite: isFavorite,
          isLocked: isLocked,
          nowMs: _nowMs(),
        );
    switch (res) {
      case DbWriteOk<DocumentRow>(:final DocumentRow value):
        AppLogger.instance.i('Document created', <String, Object?>{
          'pageCount': value.pageCount,
        });
        return _mapDocument(value);
      default:
        _throwWriteFailure(
          res,
          duplicateMessage:
              'A document with this name already exists in this folder',
        );
    }
  });

  @override
  Future<ScanDocument> addPages(
    String documentId,
    List<LibraryPageInput> pages,
  ) => _runWrite('library.addPages', () async {
    final List<NewPageInput> verified = await _verified(pages);
    return _mapDocument(
      await _db.transaction<DocumentRow>(() async {
        final DocumentRow? row = await _db.documentsDao.getById(documentId);
        if (row == null || row.deletedAtMs != null) {
          throw const AppException(AppFailure.notFound());
        }
        await _db.pagesDao.insertAll(documentId, verified, nowMs: _nowMs());
        return (await _db.documentsDao.getById(documentId))!;
      }),
    );
  });

  /// Pages whose files are really there.
  Future<List<NewPageInput>> _verified(List<LibraryPageInput> pages) async {
    final Vault vault = await _resolveVault();
    final List<NewPageInput> verifiedPages = <NewPageInput>[];
    for (final LibraryPageInput page in pages) {
      final int? origBytes = await vault.lengthOf(page.originalRelPath);
      if (origBytes == null) {
        throw const AppException(AppFailure.notFound());
      }
      int procBytes = 0;
      if (page.processedRelPath != null) {
        final int? pLen = await vault.lengthOf(page.processedRelPath!);
        if (pLen == null) {
          throw const AppException(AppFailure.notFound());
        }
        procBytes = pLen;
      }
      String? thumbRel = page.thumbRelPath;
      if (thumbRel != null && !await vault.exists(thumbRel)) {
        thumbRel = null;
      }
      verifiedPages.add(
        NewPageInput(
          originalRelPath: page.originalRelPath,
          processedRelPath: page.processedRelPath,
          thumbRelPath: thumbRel,
          widthPx: page.widthPx,
          heightPx: page.heightPx,
          sizeBytes: origBytes + procBytes,
          rotationQuarterTurns: page.rotationQuarterTurns,
          filterKey: page.filterKey,
          edits: page.edits,
        ),
      );
    }
    return verifiedPages;
  }

  @override
  Future<List<ScanDocument>> duplicateDocuments(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
    CancellationToken? cancelToken,
  }) => _runWrite('library.duplicateDocuments', () async {
    final List<DocumentRow> rows = await _ops.duplicateDocuments(
      ids,
      preallocatedDocIds: preallocatedDocIds,
      cancelToken: cancelToken,
    );
    return _hydrateDocuments(rows);
  });

  @override
  Future<ScanDocument?> mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) => _runWrite('library.mergeDocuments', () async {
    final res = await _ops.mergeDocuments(
      orderedIds,
      preallocatedDocId: preallocatedDocId,
      name: name,
      keepOriginals: keepOriginals,
      cancelToken: cancelToken,
    );
    if (res.merged == null) return null;
    if (res.deletedOriginalIds.isNotEmpty) {
      _lastUndo = _UndoMerge(res.merged!.id, res.deletedOriginalIds);
    }
    return (await _hydrateDocuments(<DocumentRow>[res.merged!])).single;
  });

  @override
  Future<void> addImportedDocuments(List<AcceptedImport> items) async {
    // Empty in W1-4; real import persistence lands with F-025/F-030.
  }

  // ---------------------------------------------------------------------------
  // Undo & Session Tag Overlay
  // ---------------------------------------------------------------------------

  @override
  Future<bool> undoLast() => _runWrite('library.undoLast', () async {
    final _DbUndoAction? action = _lastUndo;
    if (action == null) return false;
    _lastUndo = null;
    switch (action) {
      case _UndoDeleteDocs(:final List<String> docIds):
        final TrashRestoreOutcome out = await _db.trashDao.restoreDocuments(
          docIds,
          nowMs: _nowMs(),
        );
        return out.restoredIds.isNotEmpty;
      case _UndoDeleteFolder(:final String folderId):
        final FolderRestoreOutcome out = await _db.foldersDao.restore(
          folderId,
          nowMs: _nowMs(),
        );
        return out is FolderRestoreOk;
      case _UndoMove(:final Map<String, String?> prevFolderByDocId):
        final Map<String?, List<String>> grouped = <String?, List<String>>{};
        for (final MapEntry<String, String?> entry
            in prevFolderByDocId.entries) {
          grouped.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
        }
        int movedCount = 0;
        for (final MapEntry<String?, List<String>> g in grouped.entries) {
          final MoveDocumentsOutcome out = await _db.documentsDao.move(
            g.value,
            g.key,
            nowMs: _nowMs(),
          );
          movedCount += out.movedIds.length;
        }
        return movedCount > 0;
      case _UndoLock(:final Map<String, bool> prevLockedByDocId):
        final List<String> lockTrue = <String>[];
        final List<String> lockFalse = <String>[];
        for (final MapEntry<String, bool> e in prevLockedByDocId.entries) {
          (e.value ? lockTrue : lockFalse).add(e.key);
        }
        if (lockTrue.isNotEmpty) {
          await _db.documentsDao.setLocked(lockTrue, true, nowMs: _nowMs());
        }
        if (lockFalse.isNotEmpty) {
          await _db.documentsDao.setLocked(lockFalse, false, nowMs: _nowMs());
        }
        return true;
      case _UndoMoveFolder(:final folderId, :final previousParent):
        return await _db.foldersDao.move(
              folderId,
              previousParent,
              nowMs: _nowMs(),
            )
            is DbWriteOk<FolderRow>;
      case _UndoAssignTags(:final Map<String, Set<String>> prevTagsByDocId):
        final Set<String> liveTagIds =
            (await _db.tagsDao.watchAllTags().first).map((t) => t.id).toSet();
        bool anyUpdated = false;
        for (final MapEntry<String, Set<String>> e in prevTagsByDocId.entries) {
          final List<String> surviving = e.value
              .where(liveTagIds.contains)
              .toList();
          final TagAssignOutcome out = await _db.tagsDao
              .replaceTagsForDocumentWithLimit(
                e.key,
                surviving,
                maxPerDocument: TagLimits.maxTagsPerDocument,
              );
          if (out is TagAssignOk) anyUpdated = true;
        }
        return anyUpdated;
      case _UndoMerge(
        :final String mergedDocId,
        :final List<String> deletedOriginalIds,
      ):
        return _db.transaction<bool>(() async {
          await _db.trashDao.softDeleteDocuments(
            <String>[mergedDocId],
            nowMs: _nowMs(),
          );
          if (deletedOriginalIds.isNotEmpty) {
            await _db.trashDao.restoreDocuments(
              deletedOriginalIds,
              nowMs: _nowMs(),
            );
          }
          return true;
        });
    }
  });

  @override
  String? assignTags(Set<String> docIds, LibraryTagSelection desired) => null;

  @override
  Future<String?> assignTagsAsync(
    Set<String> docIds,
    LibraryTagSelection desired,
  ) => _runWrite('library.assignTags', () async {
    if (docIds.isEmpty) return null;
    final Set<String> addIds = <String>{
      for (final MapEntry<String, TriChoice> e in desired.entries)
        if (e.value == TriChoice.all) e.key,
    };
    final Set<String> removeIds = <String>{
      for (final MapEntry<String, TriChoice> e in desired.entries)
        if (e.value == TriChoice.none) e.key,
    };
    final Map<String, DocTagDelta> changes = <String, DocTagDelta>{
      for (final String id in docIds)
        id: (addTagIds: addIds, removeTagIds: removeIds),
    };
    final TagAssignOutcome out = await _db.tagsDao.applyChoicesWithLimit(
      changes,
      maxPerDocument: TagLimits.maxTagsPerDocument,
    );
    switch (out) {
      case TagAssignOk(:final Map<String, Set<String>> previousTagIdsByDocId):
        _lastUndo = _UndoAssignTags(previousTagIdsByDocId);
        return null;
      case TagAssignLimitExceeded():
        throw const AppException(
          AppFailure.validation(
            'A document can have up to ${TagLimits.maxTagsPerDocument} tags',
          ),
        );
      case TagAssignNotFound():
        throw const AppException(AppFailure.notFound());
    }
  });

  @override
  Set<String> removeTagFromAll(String tagId) => const <String>{};

  @override
  void restoreTagOnDocs(String tagId, Set<String> docIds) {}

  @override
  void restoreFromTrash(List<TrashItem> items) {}

  @override
  void revertTrashRestore(List<TrashItem> items) {}

  @override
  Future<void> dispose() async {
    _disposed = true;
  }
}

sealed class _DbUndoAction {
  const _DbUndoAction();
}

final class _UndoDeleteDocs extends _DbUndoAction {
  const _UndoDeleteDocs(this.docIds);
  final List<String> docIds;
}

final class _UndoDeleteFolder extends _DbUndoAction {
  const _UndoDeleteFolder(this.folderId);
  final String folderId;
}

final class _UndoMoveFolder extends _DbUndoAction {
  const _UndoMoveFolder(this.folderId, this.previousParent);
  final String folderId;
  final String? previousParent;
}

final class _UndoMove extends _DbUndoAction {
  const _UndoMove(this.prevFolderByDocId);
  final Map<String, String?> prevFolderByDocId;
}

final class _UndoLock extends _DbUndoAction {
  const _UndoLock(this.prevLockedByDocId);
  final Map<String, bool> prevLockedByDocId;
}

final class _UndoAssignTags extends _DbUndoAction {
  const _UndoAssignTags(this.prevTagsByDocId);
  final Map<String, Set<String>> prevTagsByDocId;
}

final class _UndoMerge extends _DbUndoAction {
  const _UndoMerge(this.mergedDocId, this.deletedOriginalIds);
  final String mergedDocId;
  final List<String> deletedOriginalIds;
}
