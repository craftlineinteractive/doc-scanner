import '../../../core/database/app_database.dart';
import '../../../core/database/database_models.dart';
import '../../../core/database/page_row_edits.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/storage/vault.dart';
import '../../../core/storage/vault_layout.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/name_validator.dart';
import '../../tags/domain/tag_rules.dart';
import '../domain/library_types.dart';

/// Multi-file Vault + SQLite atomic duplicate and merge operations.
///
/// Logs counts and failure codes only — never logs names, titles, paths, or IDs.
class DatabaseLibraryOps {
  DatabaseLibraryOps({
    required this.db,
    Vault? vault,
    Future<Vault> Function()? vaultResolver,
    required this.clock,
    required this.ids,
    Duration perFileDelay = Duration.zero,
    Duration Function()? perFileDelayReader,
  }) : assert(vault != null || vaultResolver != null),
       _vault = vault,
       _vaultResolver = vaultResolver,
       _perFileDelayReader = perFileDelayReader ?? (() => perFileDelay);

  final AppDatabase db;
  Vault? _vault;
  final Future<Vault> Function()? _vaultResolver;
  final AppClock clock;
  final IdGenerator ids;
  final Duration Function() _perFileDelayReader;

  Future<Vault> _resolveVault() async => _vault ??= await _vaultResolver!();

  int _nowMs() => clock().millisecondsSinceEpoch;

  Future<T> _retryBusy<T>(Future<T> Function() action) async {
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
        throw AppException(failure);
      }
    }
    throw const AppException(AppFailure.unknown());
  }

  /// Copies all files for [srcPage] under [targetDocId], validating that
  /// original and processed files exist on disk (`NotFoundFailure` otherwise)
  /// while degrading missing thumbnails to `null`.
  Future<({NewPageInput pageInput, DuplicatePageCopy dupCopy, int bytes})>
  _copySinglePage({
    required PageRow srcPage,
    required String targetDocId,
    required List<String> copiedRelPaths,
    CancellationToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    final Duration delay = _perFileDelayReader();
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    cancelToken?.throwIfCancelled();

    final Vault vault = await _resolveVault();
    final int? origBytes = await vault.lengthOf(srcPage.originalRelPath);
    if (origBytes == null) {
      throw const AppException(AppFailure.notFound());
    }

    final String newPageId = ids.nextId();
    final String origExt =
        VaultLayout.parse(srcPage.originalRelPath)?.ext ?? 'jpg';
    final String newOrig = VaultLayout.pageOriginal(
      targetDocId,
      newPageId,
      origExt,
    );
    await vault.copyFile(srcPage.originalRelPath, newOrig);
    copiedRelPaths.add(newOrig);

    String? newProc;
    int procBytes = 0;
    if (srcPage.processedRelPath != null) {
      final int? pLen = await vault.lengthOf(srcPage.processedRelPath!);
      if (pLen == null) {
        throw const AppException(AppFailure.notFound());
      }
      procBytes = pLen;
      final String procExt =
          VaultLayout.parse(srcPage.processedRelPath!)?.ext ?? 'jpg';
      newProc = VaultLayout.pageProcessed(targetDocId, newPageId, procExt);
      await vault.copyFile(srcPage.processedRelPath!, newProc);
      copiedRelPaths.add(newProc);
    }

    String? newThumb;
    if (srcPage.thumbRelPath != null &&
        await vault.exists(srcPage.thumbRelPath!)) {
      newThumb = VaultLayout.pageThumb(targetDocId, newPageId);
      await vault.copyFile(srcPage.thumbRelPath!, newThumb);
      copiedRelPaths.add(newThumb);
    }

    final int pageBytes = origBytes + procBytes;
    return (
      pageInput: NewPageInput(
        originalRelPath: newOrig,
        processedRelPath: newProc,
        thumbRelPath: newThumb,
        widthPx: srcPage.widthPx,
        heightPx: srcPage.heightPx,
        sizeBytes: pageBytes,
        rotationQuarterTurns: srcPage.rotationQuarterTurns,
        filterKey: srcPage.filterKey,
        edits: pageEditsOf(srcPage),
      ),
      dupCopy: DuplicatePageCopy(
        sourcePageId: srcPage.id,
        newPageId: newPageId,
        originalRelPath: newOrig,
        processedRelPath: newProc,
        thumbRelPath: newThumb,
      ),
      bytes: pageBytes,
    );
  }

  Future<void> _rollbackFiles(List<String> relPaths) async {
    if (relPaths.isEmpty) return;
    final Vault vault = await _resolveVault();
    await vault.deleteMany(relPaths);
  }

  /// Duplicates each active document in [ids], copying vault page files before
  /// committing the DB rows and unlinking any copied files on failure/cancel.
  Future<List<DocumentRow>> duplicateDocuments(
    Set<String> ids, {
    List<String>? preallocatedDocIds,
    CancellationToken? cancelToken,
  }) async {
    if (ids.isEmpty) return const <DocumentRow>[];
    final List<DocumentRow> created = <DocumentRow>[];
    int preIdx = 0;

    for (final String docId in ids) {
      cancelToken?.throwIfCancelled();
      if (!VaultLayout.isValidHexId(docId)) continue;
      final DuplicatePlan? plan = await db.documentsDao.planDuplicate(docId);
      if (plan == null) continue;

      final String newDocId =
          (preallocatedDocIds != null && preIdx < preallocatedDocIds.length)
              ? preallocatedDocIds[preIdx++]
              : this.ids.nextId();
      if (!VaultLayout.isValidHexId(newDocId)) {
        throw const AppException(AppFailure.validation('Invalid document id'));
      }

      final List<String> copiedRelPaths = <String>[];
      try {
        final List<DuplicatePageCopy> pageCopies = <DuplicatePageCopy>[];
        final List<PageRow> sourcePages = plan.sourcePages.cast<PageRow>();
        int verifiedBytes = 0;

        for (final PageRow srcPage in sourcePages) {
          final copied = await _copySinglePage(
            srcPage: srcPage,
            targetDocId: newDocId,
            copiedRelPaths: copiedRelPaths,
            cancelToken: cancelToken,
          );
          pageCopies.add(copied.dupCopy);
          verifiedBytes += copied.bytes;
        }

        cancelToken?.throwIfCancelled();
        final DuplicatePlan adjustedPlan = DuplicatePlan(
          sourceDocId: plan.sourceDocId,
          copyTitle: plan.copyTitle,
          folderId: plan.folderId,
          isFavorite: plan.isFavorite,
          isLocked: plan.isLocked,
          totalSizeBytes: verifiedBytes,
          sourcePages: plan.sourcePages,
        );

        final DbWriteResult<DocumentRow> res = await _retryBusy(
          () => db.documentsDao.commitDuplicate(
            adjustedPlan,
            newDocId,
            pageCopies,
            copyTags: true,
            maxTagsPerDocument: TagLimits.maxTagsPerDocument,
            nowMs: _nowMs(),
          ),
        );
        switch (res) {
          case DbWriteOk<DocumentRow>(:final DocumentRow value):
            created.add(value);
          case DbWriteDuplicateName<DocumentRow>():
            throw const AppException(
              AppFailure.validation(
                'A document with this name already exists in this folder',
              ),
            );
          case DbWriteNotFound<DocumentRow>():
            throw const AppException(AppFailure.notFound());
          case DbWriteInvalid<DocumentRow>(:final String reason):
            throw AppException(AppFailure.validation(reason));
        }
      } catch (_) {
        await _rollbackFiles(copiedRelPaths);
        rethrow;
      }
    }

    AppLogger.instance.i('Documents duplicated', <String, Object?>{
      'count': created.length,
    });
    return created;
  }

  /// Merges active [orderedIds] into a new root document named [name], copying
  /// page files safely before committing to SQLite, then soft-deleting sources
  /// in a second transaction when [keepOriginals] is false.
  Future<({DocumentRow? merged, List<String> deletedOriginalIds})>
  mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) async {
    final NameValidationResult validation = NameValidator.validateDocumentName(
      name,
    );
    if (!validation.isValid) {
      throw AppException(AppFailure.validation(validation.errorMessage!));
    }

    final String rootKey = normalizeNameKey(validation.trimmed);
    final List<DocumentRow> rootSiblings = await db.documentsDao.listActive(
      const DocListQuery(folderFilter: DocFolderFilter.rootOnly()),
    );
    if (rootSiblings.any((DocumentRow d) => d.titleKey == rootKey)) {
      throw const AppException(
        AppFailure.validation(
          'A document with this name already exists in this folder',
        ),
      );
    }

    final List<DocumentRow> sources = <DocumentRow>[];
    final Set<String> seenSrcIds = <String>{};
    for (final String id in orderedIds) {
      if (!VaultLayout.isValidHexId(id) || !seenSrcIds.add(id)) continue;
      final DocumentRow? row = await db.documentsDao.getById(id);
      if (row != null && row.deletedAtMs == null) {
        sources.add(row);
      }
    }
    if (sources.length < 2) {
      return (merged: null, deletedOriginalIds: const <String>[]);
    }

    final String newDocId = preallocatedDocId ?? ids.nextId();
    if (!VaultLayout.isValidHexId(newDocId)) {
      throw const AppException(AppFailure.validation('Invalid document id'));
    }

    final List<String> copiedRelPaths = <String>[];
    final List<NewPageInput> mergedPages = <NewPageInput>[];
    late DocumentRow mergedRow;

    try {
      for (final DocumentRow src in sources) {
        final List<PageRow> srcPages = await db.pagesDao.listForDocument(src.id);
        for (final PageRow srcPage in srcPages) {
          final copied = await _copySinglePage(
            srcPage: srcPage,
            targetDocId: newDocId,
            copiedRelPaths: copiedRelPaths,
            cancelToken: cancelToken,
          );
          mergedPages.add(copied.pageInput);
        }
      }

      cancelToken?.throwIfCancelled();
      final DbWriteResult<DocumentRow> res = await _retryBusy(
        () => db.documentsDao.createWithPages(
          id: newDocId,
          title: validation.trimmed,
          folderId: null,
          pages: mergedPages,
          unionTagSourceDocIds: sources
              .map((DocumentRow d) => d.id)
              .toList(),
          maxTagsPerDocument: TagLimits.maxTagsPerDocument,
          nowMs: _nowMs(),
        ),
      );
      switch (res) {
        case DbWriteOk<DocumentRow>(:final DocumentRow value):
          mergedRow = value;
        case DbWriteDuplicateName<DocumentRow>():
          throw const AppException(
            AppFailure.validation(
              'A document with this name already exists in this folder',
            ),
          );
        case DbWriteNotFound<DocumentRow>():
          throw const AppException(AppFailure.notFound());
        case DbWriteInvalid<DocumentRow>(:final String reason):
          throw AppException(AppFailure.validation(reason));
      }
    } catch (_) {
      await _rollbackFiles(copiedRelPaths);
      rethrow;
    }

    List<String> deletedOriginalIds = const <String>[];
    if (!keepOriginals) {
      final List<String> srcIds = sources.map((DocumentRow d) => d.id).toList();
      await _retryBusy(
        () => db.trashDao.softDeleteDocuments(srcIds, nowMs: _nowMs()),
      );
      deletedOriginalIds = srcIds;
    }

    AppLogger.instance.i('Documents merged', <String, Object?>{
      'sourceCount': sources.length,
      'pageCount': mergedRow.pageCount,
      'keptOriginals': keepOriginals,
    });
    return (merged: mergedRow, deletedOriginalIds: deletedOriginalIds);
  }
}
