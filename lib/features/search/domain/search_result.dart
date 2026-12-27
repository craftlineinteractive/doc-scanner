import '../../../core/widgets/mock/mock_document_page.dart';
import 'search_scope.dart';

/// How a search hit matched the query.
enum SearchMatchType { title, text, folder }

/// Indexed OCR text snippet belonging to a specific document page.
class MockOcrSnippet {
  const MockOcrSnippet({required this.page, required this.text});

  final int page;
  final String text;
}

/// Entry stored inside the mock global search index.
class SearchIndexEntry {
  const SearchIndexEntry({
    required this.id,
    required this.title,
    required this.folderName,
    required this.modifiedAt,
    required this.pageCount,
    this.folderId,
    this.foldersAbove = const <String>{},
    this.isFolder = false,
    this.isIdCard = false,
    this.isFavorite = false,
    this.tags = const <String>[],
    this.ocrSnippets = const <MockOcrSnippet>[],
    this.variant = MockDocumentVariant.invoice,
  });

  final String id;
  final String title;
  final String? folderId;

  /// Every folder this is in, at any depth.
  final Set<String> foldersAbove;
  final String folderName;
  final DateTime modifiedAt;
  final int pageCount;
  final bool isFolder;
  final bool isIdCard;
  final bool isFavorite;
  final List<String> tags;
  final List<MockOcrSnippet> ocrSnippets;
  final MockDocumentVariant variant;
}

/// Matched item produced by the global search engine.
class SearchResult {
  const SearchResult({
    required this.id,
    required this.title,
    required this.folderName,
    required this.modifiedAt,
    required this.pageCount,
    required this.isFolder,
    required this.isIdCard,
    required this.isFavorite,
    required this.matchType,
    this.folderId,
    this.snippet,
    this.matchPage,
    this.variant = MockDocumentVariant.invoice,
  });

  final String id;
  final String title;
  final String folderName;
  final String? folderId;
  final DateTime modifiedAt;
  final int pageCount;
  final bool isFolder;
  final bool isIdCard;
  final bool isFavorite;
  final String? snippet;
  final int? matchPage;
  final SearchMatchType matchType;
  final MockDocumentVariant variant;
}

/// Complete output from `search()`, holding filtered results and per-type counts.
class SearchResponse {
  const SearchResponse({
    required this.results,
    required this.allCount,
    required this.documentsCount,
    required this.foldersCount,
    required this.idCardsCount,
    required this.textMatchesCount,
    required this.favouritesCount,
  });

  static const SearchResponse empty = SearchResponse(
    results: <SearchResult>[],
    allCount: 0,
    documentsCount: 0,
    foldersCount: 0,
    idCardsCount: 0,
    textMatchesCount: 0,
    favouritesCount: 0,
  );

  final List<SearchResult> results;
  final int allCount;
  final int documentsCount;
  final int foldersCount;
  final int idCardsCount;
  final int textMatchesCount;
  final int favouritesCount;

  int countFor(SearchTypeFilter filter) {
    switch (filter) {
      case SearchTypeFilter.all:
        return allCount;
      case SearchTypeFilter.documents:
        return documentsCount;
      case SearchTypeFilter.folders:
        return foldersCount;
      case SearchTypeFilter.idCards:
        return idCardsCount;
      case SearchTypeFilter.textMatches:
        return textMatchesCount;
      case SearchTypeFilter.favourites:
        return favouritesCount;
    }
  }
}
