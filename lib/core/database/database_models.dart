import '../models/page_edits.dart';

/// Core database clock callback returning UTC milliseconds since epoch.
typedef ClockMs = int Function();

/// Maximum name/title length accepted by raw DAO operations (domain validators
/// enforce stricter UI caps such as 40 chars).
const int kMaxDatabaseNameLength = 200;

/// Sort columns supported by [DocumentsDao] active list queries.
enum DocSortColumn {
  dateModified,
  title,
  sizeBytes,
  pageCount,
  lastOpened,
}

/// Sort direction applied to document queries.
enum SortDirection { asc, desc }

/// Folder scope filter for [DocumentsDao] list queries.
sealed class DocFolderFilter {
  const DocFolderFilter();

  const factory DocFolderFilter.all() = AllFoldersFilter;
  const factory DocFolderFilter.rootOnly() = RootFolderFilter;
  const factory DocFolderFilter.inFolder(String folderId) = SpecificFolderFilter;
}

final class AllFoldersFilter extends DocFolderFilter {
  const AllFoldersFilter();
}

final class RootFolderFilter extends DocFolderFilter {
  const RootFolderFilter();
}

final class SpecificFolderFilter extends DocFolderFilter {
  const SpecificFolderFilter(this.folderId);
  final String folderId;
}

/// Parameter object for [DocumentsDao.listActive] and [DocumentsDao.watchActive].
class DocListQuery {
  const DocListQuery({
    this.folderFilter = const DocFolderFilter.all(),
    this.sortBy = DocSortColumn.dateModified,
    this.direction = SortDirection.desc,
    this.onlyFavourites = false,
    this.tagId,
    this.limit,
    this.offset = 0,
  });

  final DocFolderFilter folderFilter;
  final DocSortColumn sortBy;
  final SortDirection direction;
  final bool onlyFavourites;
  final String? tagId;
  final int? limit;
  final int offset;
}

/// Input payload for creating a page row inside [DocumentsDao.createWithPages]
/// or [PagesDao.insertAll].
class NewPageInput {
  const NewPageInput({
    required this.originalRelPath,
    this.processedRelPath,
    this.thumbRelPath,
    this.widthPx = 0,
    this.heightPx = 0,
    this.sizeBytes = 0,
    this.rotationQuarterTurns = 0,
    this.filterKey = 'original',
    this.edits = PageEdits.none,
  });

  final String originalRelPath;
  final String? processedRelPath;
  final String? thumbRelPath;
  final int widthPx;
  final int heightPx;
  final int sizeBytes;
  final int rotationQuarterTurns;
  final String filterKey;
  final PageEdits edits;
}

/// Typed outcome for create/rename writes that check active-scope uniqueness.
sealed class DbWriteResult<T> {
  const DbWriteResult();

  const factory DbWriteResult.ok(T value) = DbWriteOk<T>;
  const factory DbWriteResult.duplicateName() = DbWriteDuplicateName<T>;
  const factory DbWriteResult.notFound() = DbWriteNotFound<T>;
  const factory DbWriteResult.invalidInput(String reason) = DbWriteInvalid<T>;
}

final class DbWriteOk<T> extends DbWriteResult<T> {
  const DbWriteOk(this.value);
  final T value;
}

final class DbWriteDuplicateName<T> extends DbWriteResult<T> {
  const DbWriteDuplicateName();
}

final class DbWriteNotFound<T> extends DbWriteResult<T> {
  const DbWriteNotFound();
}

final class DbWriteInvalid<T> extends DbWriteResult<T> {
  const DbWriteInvalid(this.reason);
  final String reason;
}

/// Result of restoring a soft-deleted folder and its cascade-trashed docs.
sealed class FolderRestoreOutcome {
  const FolderRestoreOutcome();
}

final class FolderRestoreOk extends FolderRestoreOutcome {
  const FolderRestoreOk({required this.restoredDocumentIds});
  final List<String> restoredDocumentIds;
}

final class FolderRestoreConflict extends FolderRestoreOutcome {
  const FolderRestoreConflict({required this.conflictingName});
  final String conflictingName;
}

final class FolderRestoreNotFound extends FolderRestoreOutcome {
  const FolderRestoreNotFound();
}

/// Result of moving documents into a target folder (or root when `null`).
class MoveDocumentsOutcome {
  const MoveDocumentsOutcome({
    required this.movedIds,
    required this.skippedClashIds,
  });

  final List<String> movedIds;
  final List<String> skippedClashIds;
}

/// Result of restoring trashed documents, flagging any moved to root because
/// their parent folder no longer exists or remains in Trash.
class TrashRestoreOutcome {
  const TrashRestoreOutcome({
    required this.restoredIds,
    required this.restoredToRootIds,
  });

  final List<String> restoredIds;
  final List<String> restoredToRootIds;
}

/// Result of permanently deleting trashed documents/folders: lists all relative
/// vault paths whose files the storage layer should unlink afterward.
class TrashPurgeOutcome {
  const TrashPurgeOutcome({
    required this.deletedDocumentIds,
    required this.deletedFolderIds,
    required this.relativeFilePaths,
  });

  final List<String> deletedDocumentIds;
  final List<String> deletedFolderIds;
  final List<String> relativeFilePaths;
}

/// Tag row paired with active document link count from a single aggregate query.
class TagWithCount {
  const TagWithCount({
    required this.id,
    required this.name,
    required this.nameKey,
    required this.colorKey,
    required this.createdAtMs,
    required this.activeDocumentCount,
  });

  final String id;
  final String name;
  final String nameKey;
  final String colorKey;
  final int createdAtMs;
  final int activeDocumentCount;
}

/// Read-only duplication plan produced by `DocumentsDao.planDuplicate`.
class DuplicatePlan {
  const DuplicatePlan({
    required this.sourceDocId,
    required this.copyTitle,
    required this.folderId,
    required this.isFavorite,
    required this.isLocked,
    required this.totalSizeBytes,
    required this.sourcePages,
  });

  final String sourceDocId;
  final String copyTitle;
  final String? folderId;
  final bool isFavorite;
  final bool isLocked;
  final int totalSizeBytes;
  final List<Object> sourcePages;
}

/// Newly copied vault paths paired 1:1 with a source page in [DuplicatePlan].
class DuplicatePageCopy {
  const DuplicatePageCopy({
    required this.sourcePageId,
    required this.newPageId,
    required this.originalRelPath,
    this.processedRelPath,
    this.thumbRelPath,
  });

  final String sourcePageId;
  final String newPageId;
  final String originalRelPath;
  final String? processedRelPath;
  final String? thumbRelPath;
}
