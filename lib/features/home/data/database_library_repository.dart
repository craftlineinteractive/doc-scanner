import 'dart:async';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_models.dart';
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
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../import_export/domain/import_rules.dart';
import '../../tags/domain/tag_rules.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/library_repository.dart';
import '../domain/library_types.dart';
import '../domain/sort_option.dart';
import 'database_library_ops.dart';

/// Persistent Drift + [Vault] implementation of [LibraryRepository].
///
/// Logs counts and failure codes only — never logs names, titles, paths, or IDs.
class DatabaseLibraryRepository implements LibraryRepository {
  DatabaseLibraryRepository({
    required AppDatabase db,
    Vault? vault,
    Future<Vault> Function()? vaultResolver,
    AppClock? clock,
    IdGenerator? idGenerator,
    Duration perFileDelay = Duration.zero,
    Duration Function()? perFileDelayReader,
  }) : assert(vault != null || vaultResolver != null),
       _db = db,
       _vault = vault,
       _vaultResolver = vaultResolver,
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
  final AppClock _clock;
  final IdGenerator _ids;
  late final DatabaseLibraryOps _ops;

  Future<Vault> _resolveVault() async => _vault ??= await _vaultResolver!();

  /// Session-only tag overlay preserved in memory until F-011 tag persistence.
  final Map<String, Set<String>> _sessionDocTags = <String, Set<String>>{};
  final StreamController<void> _tagOverlayController =
      StreamController<void>.broadcast();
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
    );
  }

  ScanDocument _mapDocument(DocumentRow row) {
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
      tagIds: Set<String>.unmodifiable(
        _sessionDocTags[row.id] ?? const <String>{},
      ),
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
      createdAtMs: row.createdAtMs,
    );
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
      controller.add(
        latestFolders!
            .map((FolderRow f) => _mapFolder(f, latestCounts![f.id] ?? 0))
            .toList(),
      );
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
    StreamSubscription<void>? tagsSub;
    List<DocumentRow>? latestRows;

    void emitIfReady() {
      if (controller.isClosed || _disposed || latestRows == null) return;
      controller.add(latestRows!.map(_mapDocument).toList());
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
        tagsSub = _tagOverlayController.stream.listen((_) => emitIfReady());
      },
      onCancel: () async {
        await docsSub?.cancel();
        await tagsSub?.cancel();
        docsSub = null;
        tagsSub = null;
      },
    );
    return controller.stream;
  }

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
    return rows.map((FolderRow f) => _mapFolder(f, counts[f.id] ?? 0)).toList();
  });

  @override
  Future<ScanFolder?> getFolder(String folderId) => _runSafe(
    'getFolder',
    () async {
      if (!VaultLayout.isValidHexId(folderId)) return null;
      final FolderRow? row = await _db.foldersDao.getById(folderId);
      if (row == null || row.deletedAtMs != null) return null;
      final Map<String, int> counts = await _db.foldersDao.itemCounts();
      return _mapFolder(row, counts[row.id] ?? 0);
    },
  );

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
    return rows.map(_mapDocument).toList();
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
      return _mapDocument(row);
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
  }) => _runSafe('createFolder', () async {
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
  Future<void> renameFolder(String folderId, String newName) => _runSafe(
    'renameFolder',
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
  }) => _runSafe('updateFolderStyle', () async {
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
  Future<int> softDeleteFolder(String folderId) => _runSafe(
    'softDeleteFolder',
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
  Future<LibraryRestoreResult> restoreFolder(String folderId) => _runSafe(
    'restoreFolder',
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
  ) => _runSafe('moveDocuments', () async {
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
  Future<void> renameDocument(String documentId, String newTitle) => _runSafe(
    'renameDocument',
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
  Future<bool> toggleFavourite(Set<String> ids) => _runSafe(
    'toggleFavourite',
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
  Future<void> setLocked(Set<String> ids, bool locked) => _runSafe(
    'setLocked',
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
  Future<void> markOpened(String documentId) => _runSafe('markOpened', () async {
    if (!VaultLayout.isValidHexId(documentId)) return;
    await _db.documentsDao.markOpened(documentId, nowMs: _nowMs());
  });

  @override
  Future<int> softDeleteDocuments(Set<String> ids) => _runSafe(
    'softDeleteDocuments',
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
  Future<LibraryRestoreResult> restoreDocuments(Set<String> ids) => _runSafe(
    'restoreDocuments',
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
  }) => _runSafe('createDocumentFromPageFiles', () async {
    final NameValidationResult validation = NameValidator.validateDocumentName(
      title,
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }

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
        ),
      );
    }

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
  Future<List<ScanDocument>> duplicateDocuments(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
    CancellationToken? cancelToken,
  }) => _runSafe('duplicateDocuments', () async {
    final List<DocumentRow> rows = await _ops.duplicateDocuments(
      ids,
      preallocatedDocIds: preallocatedDocIds,
      cancelToken: cancelToken,
    );
    return rows.map(_mapDocument).toList();
  });

  @override
  Future<ScanDocument?> mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) => _runSafe('mergeDocuments', () async {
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
    return _mapDocument(res.merged!);
  });

  @override
  Future<void> addImportedDocuments(List<AcceptedImport> items) async {
    // Empty in W1-4; real import persistence lands with F-025/F-030.
  }

  // ---------------------------------------------------------------------------
  // Undo & Session Tag Overlay
  // ---------------------------------------------------------------------------

  @override
  Future<bool> undoLast() => _runSafe('undoLast', () async {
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
      case _UndoAssignTags(:final Map<String, Set<String>> prevTagsByDocId):
        for (final MapEntry<String, Set<String>> e in prevTagsByDocId.entries) {
          _sessionDocTags[e.key] = Set<String>.from(e.value);
        }
        _notifyTagOverlayChanged();
        return true;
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

  void _notifyTagOverlayChanged() {
    if (!_disposed && !_tagOverlayController.isClosed) {
      _tagOverlayController.add(null);
    }
  }

  @override
  String? assignTags(Set<String> docIds, LibraryTagSelection desired) {
    if (docIds.isEmpty) return null;
    final Map<String, Set<String>> prev = <String, Set<String>>{
      for (final String id in docIds)
        id: Set<String>.from(_sessionDocTags[id] ?? const <String>{}),
    };
    final TagAssignmentResult res = applyTagSelection(prev, desired);
    if (!res.isValid) return res.error;
    for (final MapEntry<String, Set<String>> entry in res.updated!.entries) {
      _sessionDocTags[entry.key] = entry.value;
    }
    _lastUndo = _UndoAssignTags(prev);
    _notifyTagOverlayChanged();
    return null;
  }

  @override
  Set<String> removeTagFromAll(String tagId) {
    final Set<String> affected = <String>{};
    for (final MapEntry<String, Set<String>> e in _sessionDocTags.entries) {
      if (e.value.remove(tagId)) {
        affected.add(e.key);
      }
    }
    if (affected.isNotEmpty) _notifyTagOverlayChanged();
    return affected;
  }

  @override
  void restoreTagOnDocs(String tagId, Set<String> docIds) {
    bool changed = false;
    for (final String id in docIds) {
      final Set<String> current = _sessionDocTags.putIfAbsent(
        id,
        () => <String>{},
      );
      if (current.add(tagId)) changed = true;
    }
    if (changed) _notifyTagOverlayChanged();
  }

  @override
  void restoreFromTrash(List<TrashItem> items) {}

  @override
  void revertTrashRestore(List<TrashItem> items) {}

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _tagOverlayController.close();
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
