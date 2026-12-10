/// Category filter tabs and quick filters for global search.
enum SearchTypeFilter {
  all,
  documents,
  folders,
  idCards,
  textMatches,
  favourites,
}

/// Sort ordering options for search results.
enum SearchSort { relevance, newest, oldest, nameAsc }

/// Date window filters relative to mock reference date.
enum SearchDateFilter { anyTime, today, last7Days, last30Days }

/// Immutable search query and filter configuration.
class SearchQuery {
  const SearchQuery({
    this.text = '',
    this.type = SearchTypeFilter.all,
    this.sort = SearchSort.relevance,
    this.date = SearchDateFilter.anyTime,
    this.folderId,
    this.includeOcrText = true,
  });

  final String text;
  final SearchTypeFilter type;
  final SearchSort sort;
  final SearchDateFilter date;
  final String? folderId;
  final bool includeOcrText;

  bool get hasActiveFilters =>
      type != SearchTypeFilter.all ||
      sort != SearchSort.relevance ||
      date != SearchDateFilter.anyTime ||
      folderId != null;

  /// True when the UI should display results/empty state rather than recent hub.
  bool get isSearchActive =>
      text.trim().isNotEmpty ||
      type != SearchTypeFilter.all ||
      folderId != null ||
      date != SearchDateFilter.anyTime;

  SearchQuery copyWith({
    String? text,
    SearchTypeFilter? type,
    SearchSort? sort,
    SearchDateFilter? date,
    String? folderId,
    bool clearFolder = false,
    bool? includeOcrText,
  }) {
    return SearchQuery(
      text: text ?? this.text,
      type: type ?? this.type,
      sort: sort ?? this.sort,
      date: date ?? this.date,
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      includeOcrText: includeOcrText ?? this.includeOcrText,
    );
  }
}
