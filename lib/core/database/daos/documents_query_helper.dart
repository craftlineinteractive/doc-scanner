import 'package:drift/drift.dart';

import '../app_database.dart';
import '../database_models.dart';
import '../natural_order.dart';
import '../tables/documents_table.dart';

/// Shared SQL expression builder for [DocumentsDao.listActive] and `watchActive`.
SimpleSelectStatement<$DocumentsTable, DocumentRow> buildActiveDocumentsQuery(
  $DocumentsTable documents,
  $DocumentTagsTable documentTags,
  SimpleSelectStatement<$DocumentsTable, DocumentRow> Function() selectDocs,
  JoinedSelectStatement<HasResultSet, dynamic> Function() selectOnlyTagLinks,
  DocListQuery query,
) {
  final SimpleSelectStatement<$DocumentsTable, DocumentRow> stmt = selectDocs();

  stmt.where(
    (Documents t) => activeDocumentsFilter(
      t,
      documentTags,
      selectOnlyTagLinks,
      query,
    ),
  );

  stmt.orderBy(<OrderingTerm Function(Documents)>[
    (Documents t) {
      final OrderingMode mode = query.direction == SortDirection.asc
          ? OrderingMode.asc
          : OrderingMode.desc;
      return switch (query.sortBy) {
        DocSortColumn.dateModified => OrderingTerm(
          expression: t.modifiedAtMs,
          mode: mode,
        ),
        DocSortColumn.title => OrderingTerm(
          expression: t.titleKey.collate(naturalOrder),
          mode: mode,
        ),
        DocSortColumn.sizeBytes => OrderingTerm(
          expression: t.sizeBytes,
          mode: mode,
        ),
        DocSortColumn.pageCount => OrderingTerm(
          expression: t.pageCount,
          mode: mode,
        ),
        DocSortColumn.lastOpened => OrderingTerm(
          expression: t.lastOpenedAtMs,
          mode: mode,
          nulls: NullsOrder.last,
        ),
      };
    },
    if (query.sortBy != DocSortColumn.title)
      (Documents t) => OrderingTerm.asc(t.titleKey.collate(naturalOrder)),
    (Documents t) => OrderingTerm.asc(t.id),
  ]);

  if (query.limit != null) {
    stmt.limit(query.limit!, offset: query.offset);
  }
  return stmt;
}

/// Rows matched by [query], without its order and limit.
Expression<bool> activeDocumentsFilter(
  Documents t,
  $DocumentTagsTable documentTags,
  JoinedSelectStatement<HasResultSet, dynamic> Function() selectOnlyTagLinks,
  DocListQuery query,
) {
  Expression<bool> pred = t.deletedAtMs.isNull();

  switch (query.folderFilter) {
    case AllFoldersFilter():
      break;
    case RootFolderFilter():
      pred = pred & t.folderId.isNull();
    case SpecificFolderFilter(:final String folderId):
      pred = pred & t.folderId.equals(folderId);
  }

  if (query.onlyFavourites) {
    pred = pred & t.isFavorite.equals(true);
  }

  if (query.tagId != null) {
    final JoinedSelectStatement<HasResultSet, dynamic> tagSubquery =
        selectOnlyTagLinks()
          ..addColumns(<Expression<Object>>[documentTags.documentId])
          ..where(documentTags.tagId.equals(query.tagId!));
    pred = pred & t.id.isInQuery(tagSubquery);
  }
  return pred;
}
