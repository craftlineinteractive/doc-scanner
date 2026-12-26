import '../../../core/models/scan_document.dart';
import 'sort_option.dart';

/// What the Home list asks for. With [tagId] it covers every folder,
/// otherwise only documents outside folders.
class HomeDocumentsQuery {
  const HomeDocumentsQuery({
    required this.sort,
    required this.limit,
    this.tagId,
  });

  final SortOption sort;
  final int limit;
  final String? tagId;

  @override
  bool operator ==(Object other) =>
      other is HomeDocumentsQuery &&
      other.sort == sort &&
      other.limit == limit &&
      other.tagId == tagId;

  @override
  int get hashCode => Object.hash(sort, limit, tagId);
}

/// The first documents of a [HomeDocumentsQuery] and how many match in all.
class HomeDocumentsPage {
  const HomeDocumentsPage({required this.documents, required this.totalCount});

  static const HomeDocumentsPage empty = HomeDocumentsPage(
    documents: <ScanDocument>[],
    totalCount: 0,
  );

  final List<ScanDocument> documents;
  final int totalCount;

  /// Same rules as the database query, over documents already in memory.
  factory HomeDocumentsPage.fromAll(
    List<ScanDocument> all,
    HomeDocumentsQuery query,
  ) {
    final String? tagId = query.tagId;
    final List<ScanDocument> matching = all
        .where(
          (ScanDocument d) =>
              tagId == null ? d.folderId == null : d.tagIds.contains(tagId),
        )
        .toList();
    return HomeDocumentsPage(
      documents: sortDocuments(
        matching,
        query.sort,
      ).take(query.limit).toList(),
      totalCount: matching.length,
    );
  }
}
