import '../../../core/models/scan_document.dart';
import 'search_result.dart';
import 'search_scope.dart';

/// Pure Dart global search function matching titles, tags, folders, and OCR text.
SearchResponse search(
  List<SearchIndexEntry> index,
  SearchQuery query, {
  DateTime? referenceDate,
}) {
  final DateTime today = referenceDate ?? ScanDocument.mockToday;
  final String normalized = query.text.trim().toLowerCase();

  final List<SearchResult> candidates = <SearchResult>[];

  for (final SearchIndexEntry entry in index) {
    if (!_matchesFolderFilter(entry, query.folderId)) continue;
    if (!_matchesDateFilter(entry.modifiedAt, query.date, today)) continue;

    final SearchResult? matched = _matchEntry(
      entry: entry,
      normalizedQuery: normalized,
      queryType: query.type,
      includeOcrText: query.includeOcrText,
    );
    if (matched != null) {
      candidates.add(matched);
    }
  }

  // Per-type counts derived before applying the active type chip filter.
  final int allCount = candidates.length;
  final int documentsCount = candidates
      .where(
        (SearchResult r) => !r.isFolder && r.matchType != SearchMatchType.text,
      )
      .length;
  final int foldersCount = candidates
      .where((SearchResult r) => r.isFolder)
      .length;
  final int idCardsCount = candidates
      .where((SearchResult r) => r.isIdCard)
      .length;
  final int textMatchesCount = candidates
      .where((SearchResult r) => r.matchType == SearchMatchType.text)
      .length;
  final int favouritesCount = candidates
      .where((SearchResult r) => r.isFavorite)
      .length;

  final List<SearchResult> filtered = candidates.where((SearchResult r) {
    switch (query.type) {
      case SearchTypeFilter.all:
        return true;
      case SearchTypeFilter.documents:
        return !r.isFolder && r.matchType != SearchMatchType.text;
      case SearchTypeFilter.folders:
        return r.isFolder;
      case SearchTypeFilter.idCards:
        return r.isIdCard;
      case SearchTypeFilter.textMatches:
        return r.matchType == SearchMatchType.text;
      case SearchTypeFilter.favourites:
        return r.isFavorite;
    }
  }).toList();

  filtered.sort(
    (SearchResult a, SearchResult b) =>
        _compareResults(a, b, query.sort, normalized),
  );

  return SearchResponse(
    results: filtered,
    allCount: allCount,
    documentsCount: documentsCount,
    foldersCount: foldersCount,
    idCardsCount: idCardsCount,
    textMatchesCount: textMatchesCount,
    favouritesCount: favouritesCount,
  );
}

bool _matchesFolderFilter(SearchIndexEntry entry, String? folderId) {
  if (folderId == null || entry.foldersAbove.contains(folderId)) return true;
  if (entry.isFolder) return entry.id == folderId;
  return entry.folderId == folderId;
}

bool _matchesDateFilter(
  DateTime modifiedAt,
  SearchDateFilter filter,
  DateTime reference,
) {
  final DateTime refDay = DateTime(
    reference.year,
    reference.month,
    reference.day,
  );
  final DateTime entryDay = DateTime(
    modifiedAt.year,
    modifiedAt.month,
    modifiedAt.day,
  );
  final int diffDays = refDay.difference(entryDay).inDays;

  switch (filter) {
    case SearchDateFilter.anyTime:
      return true;
    case SearchDateFilter.today:
      return diffDays == 0;
    case SearchDateFilter.last7Days:
      return diffDays >= 0 && diffDays <= 7;
    case SearchDateFilter.last30Days:
      return diffDays >= 0 && diffDays <= 30;
  }
}

SearchResult? _matchEntry({
  required SearchIndexEntry entry,
  required String normalizedQuery,
  required SearchTypeFilter queryType,
  required bool includeOcrText,
}) {
  if (normalizedQuery.isEmpty) {
    if (queryType == SearchTypeFilter.textMatches) {
      if (!includeOcrText || entry.ocrSnippets.isEmpty) return null;
      final MockOcrSnippet first = entry.ocrSnippets.first;
      return _toResult(
        entry,
        SearchMatchType.text,
        snippet: first.text,
        matchPage: first.page,
      );
    }
    return _toResult(
      entry,
      entry.isFolder ? SearchMatchType.folder : SearchMatchType.title,
    );
  }

  final bool titleHit = entry.title.toLowerCase().contains(normalizedQuery);
  final bool tagHit = entry.tags.any(
    (String tag) => tag.toLowerCase().contains(normalizedQuery),
  );

  if (entry.isFolder && titleHit) {
    return _toResult(entry, SearchMatchType.folder);
  }
  if (!entry.isFolder && (titleHit || tagHit)) {
    return _toResult(entry, SearchMatchType.title);
  }

  if (!entry.isFolder && includeOcrText) {
    for (final MockOcrSnippet s in entry.ocrSnippets) {
      if (s.text.toLowerCase().contains(normalizedQuery)) {
        return _toResult(
          entry,
          SearchMatchType.text,
          snippet: s.text,
          matchPage: s.page,
        );
      }
    }
  }

  return null;
}

SearchResult _toResult(
  SearchIndexEntry entry,
  SearchMatchType matchType, {
  String? snippet,
  int? matchPage,
}) {
  return SearchResult(
    id: entry.id,
    title: entry.title,
    folderName: entry.folderName,
    folderId: entry.folderId,
    modifiedAt: entry.modifiedAt,
    pageCount: entry.pageCount,
    isFolder: entry.isFolder,
    isIdCard: entry.isIdCard,
    isFavorite: entry.isFavorite,
    matchType: matchType,
    snippet: snippet,
    matchPage: matchPage,
    variant: entry.variant,
  );
}

int _compareResults(
  SearchResult a,
  SearchResult b,
  SearchSort sort,
  String normalizedQuery,
) {
  switch (sort) {
    case SearchSort.newest:
      return b.modifiedAt.compareTo(a.modifiedAt);
    case SearchSort.oldest:
      return a.modifiedAt.compareTo(b.modifiedAt);
    case SearchSort.nameAsc:
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    case SearchSort.relevance:
      final int rankDiff =
          _rankScore(b, normalizedQuery) - _rankScore(a, normalizedQuery);
      if (rankDiff != 0) return rankDiff;
      return b.modifiedAt.compareTo(a.modifiedAt);
  }
}

int _rankScore(SearchResult r, String normalizedQuery) {
  if (normalizedQuery.isEmpty) {
    return r.matchType == SearchMatchType.title ? 2 : 1;
  }
  final String lowerTitle = r.title.toLowerCase();
  if (lowerTitle.startsWith(normalizedQuery)) return 4;
  if (lowerTitle.contains(normalizedQuery)) return 3;
  if (r.matchType == SearchMatchType.title ||
      r.matchType == SearchMatchType.folder) {
    return 2;
  }
  return 1;
}
