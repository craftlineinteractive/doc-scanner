import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../app_lock/application/app_lock_providers.dart';
import '../../app_lock/domain/document_lock_rules.dart';
import '../../home/application/home_providers.dart';
import '../../home/application/library_store.dart';
import '../../tags/application/tags_store.dart';
import '../../tags/domain/tag.dart';
import '../domain/search_engine.dart';
import '../domain/search_result.dart';
import '../domain/search_scope.dart';

/// Extra demo search entries injected only when demo mode is enabled.
final Provider<List<SearchIndexEntry>> searchDemoEntriesProvider =
    Provider<List<SearchIndexEntry>>((Ref ref) => const <SearchIndexEntry>[]);

/// Extra demo OCR snippets keyed by docId (empty in production).
final Provider<Map<String, List<MockOcrSnippet>>> searchDemoOcrSnippetsProvider =
    Provider<Map<String, List<MockOcrSnippet>>>(
      (Ref ref) => const <String, List<MockOcrSnippet>>{},
    );

/// Initial recent search terms (empty in production; populated in demo mode).
final Provider<List<String>> initialRecentSearchesProvider =
    Provider<List<String>>((Ref ref) => const <String>[]);

/// Override list of recently opened docs (empty in production).
final Provider<List<ScanDocument>?> recentlyOpenedOverrideProvider =
    Provider<List<ScanDocument>?>((Ref ref) => null);

/// Combined UI state for the Global Search feature.
class SearchUiState {
  const SearchUiState({
    this.query = const SearchQuery(),
    this.response = SearchResponse.empty,
    this.recentSearches = const <String>[],
  });

  static const int maxRecentSearches = 8;

  final SearchQuery query;
  final SearchResponse response;
  final List<String> recentSearches;

  SearchUiState copyWith({
    SearchQuery? query,
    SearchResponse? response,
    List<String>? recentSearches,
  }) {
    return SearchUiState(
      query: query ?? this.query,
      response: response ?? this.response,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }
}

/// Manages live debounced global search, filters, OCR toggle, and recent terms.
class SearchNotifier extends Notifier<SearchUiState> {
  static const Duration _debounceDuration = Duration(milliseconds: 180);
  Timer? _debounceTimer;
  late List<SearchIndexEntry> _index;

  @override
  SearchUiState build() {
    final List<SearchIndexEntry> demoEntries = ref.watch(
      searchDemoEntriesProvider,
    );
    final Map<String, List<MockOcrSnippet>> demoSnippets = ref.watch(
      searchDemoOcrSnippetsProvider,
    );
    final LibraryState library = ref.watch(libraryStoreProvider);
    final List<Tag> allTags = ref.watch(tagsStoreProvider).tags;
    final Map<String, String> tagNames = <String, String>{
      for (final Tag t in allTags) t.id: t.name,
    };
    final Map<String, List<ScanFolder>> paths = <String, List<ScanFolder>>{
      for (final ScanFolder f in library.folders) f.id: library.folderPath(f.id),
    };
    String nameOf(Iterable<ScanFolder>? path, String otherwise) =>
        path == null || path.isEmpty
        ? otherwise
        : path.map((ScanFolder f) => f.name).join(' › ');
    Set<String> idsOf(String? folderId) => <String>{
      for (final ScanFolder f in paths[folderId] ?? const <ScanFolder>[]) f.id,
    };

    if (demoEntries.isNotEmpty) {
      _index = demoEntries;
    } else {
      _index = <SearchIndexEntry>[
        for (final ScanFolder f in library.folders)
          SearchIndexEntry(
            id: f.id,
            title: f.name,
            folderId: f.id,
            foldersAbove: idsOf(f.id),
            folderName: nameOf(
              paths[f.id]!.where((ScanFolder a) => a.id != f.id),
              'All folders',
            ),
            modifiedAt: f.lastModified,
            pageCount: f.itemCount,
            isFolder: true,
          ),
        for (final ScanDocument doc in library.documents)
          SearchIndexEntry(
            id: doc.id,
            title: doc.title,
            folderId: doc.folderId ?? 'root',
            foldersAbove: idsOf(doc.folderId),
            folderName: nameOf(paths[doc.folderId], 'Home'),
            modifiedAt: doc.modifiedAt,
            pageCount: doc.pageCount,
            isIdCard: doc.thumbnailVariant == MockDocumentVariant.idCard,
            isFavorite: doc.isFavorite,
            tags: <String>[
              for (final String tid in doc.tagIds)
                if (tagNames[tid] != null) tagNames[tid]!,
            ],
            ocrSnippets: demoSnippets[doc.id] ?? const <MockOcrSnippet>[],
            variant: doc.thumbnailVariant,
          ),
      ];
    }

    ref.onDispose(() {
      _debounceTimer?.cancel();
    });
    return SearchUiState(
      recentSearches: ref.watch(initialRecentSearchesProvider),
    );
  }

  /// Updates search text with a short debounce timer cancelled on dispose.
  void setTextDebounced(String text) {
    final SearchQuery nextQuery = state.query.copyWith(text: text);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      _applyQuery(nextQuery);
    });
    state = state.copyWith(query: nextQuery);
  }

  /// Executes search immediately (used by chip taps, submit, and gallery states).
  void setTextImmediate(String text) {
    _debounceTimer?.cancel();
    _applyQuery(state.query.copyWith(text: text));
  }

  /// Records a non-empty submitted query at the front of recent searches.
  void submitQuery(String text) {
    _debounceTimer?.cancel();
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      clearSearch();
      return;
    }

    final List<String> updatedRecent = <String>[
      trimmed,
      ...state.recentSearches.where(
        (String item) => item.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(SearchUiState.maxRecentSearches).toList();

    final SearchQuery nextQuery = state.query.copyWith(text: trimmed);
    state = state.copyWith(
      query: nextQuery,
      response: nextQuery.isSearchActive
          ? search(
              _index,
              nextQuery,
              referenceDate: ref.read(libraryClockProvider)(),
            )
          : SearchResponse.empty,
      recentSearches: updatedRecent,
    );
  }

  void clearSearch() {
    _debounceTimer?.cancel();
    _applyQuery(const SearchQuery());
  }

  void setTypeFilter(SearchTypeFilter type) {
    _debounceTimer?.cancel();
    _applyQuery(state.query.copyWith(type: type));
  }

  void setIncludeOcr(bool includeOcr) {
    _debounceTimer?.cancel();
    _applyQuery(state.query.copyWith(includeOcrText: includeOcr));
  }

  void setFolderFilter(String? folderId) {
    _debounceTimer?.cancel();
    _applyQuery(
      state.query.copyWith(
        folderId: folderId,
        clearFolder: folderId == null,
      ),
    );
  }

  void applyFilters({
    required SearchTypeFilter type,
    required SearchDateFilter date,
    required SearchSort sort,
    required String? folderId,
  }) {
    _debounceTimer?.cancel();
    _applyQuery(
      state.query.copyWith(
        type: type,
        date: date,
        sort: sort,
        folderId: folderId,
        clearFolder: folderId == null,
      ),
    );
  }

  void clearRecentSearches() {
    state = state.copyWith(recentSearches: const <String>[]);
  }

  void _applyQuery(SearchQuery nextQuery) {
    final bool hasPin = ref.read(pinVaultProvider).hasPin;
    final Set<String> unlocked = ref.read(sessionUnlockedDocumentsProvider);
    final Map<String, ScanDocument> docsById = <String, ScanDocument>{
      for (final ScanDocument d in ref.read(libraryStoreProvider).documents)
        d.id: d,
    };
    final List<SearchIndexEntry> effectiveIndex = _index.map((entry) {
      if (entry.isFolder) return entry;
      final ScanDocument? doc = docsById[entry.id];
      final bool isLocked = doc?.isLocked ?? false;
      final bool canSearchSnippet = searchSnippetVisible(
        isLocked: isLocked,
        hasPin: hasPin,
        isSessionUnlocked: unlocked.contains(entry.id),
      );
      if (canSearchSnippet) return entry;
      return SearchIndexEntry(
        id: entry.id,
        title: entry.title,
        folderName: entry.folderName,
        modifiedAt: entry.modifiedAt,
        pageCount: entry.pageCount,
        folderId: entry.folderId,
        isFolder: entry.isFolder,
        isIdCard: entry.isIdCard,
        isFavorite: entry.isFavorite,
        tags: entry.tags,
        ocrSnippets: const <MockOcrSnippet>[],
        variant: entry.variant,
      );
    }).toList();

    final SearchResponse response = nextQuery.isSearchActive
        ? search(
            effectiveIndex,
            nextQuery,
            referenceDate: ref.read(libraryClockProvider)(),
          )
        : SearchResponse.empty;
    state = state.copyWith(query: nextQuery, response: response);
  }
}

/// Primary search state provider.
final NotifierProvider<SearchNotifier, SearchUiState> searchProvider =
    NotifierProvider<SearchNotifier, SearchUiState>(SearchNotifier.new);

/// Live list of folders for filter selection.
final Provider<List<ScanFolder>> searchFoldersProvider =
    Provider<List<ScanFolder>>(
      (Ref ref) => ref.watch(libraryStoreProvider).folders,
    );

/// Recently opened documents shown in empty search hub (empty in production).
final Provider<List<ScanDocument>> recentlyOpenedDocsProvider =
    Provider<List<ScanDocument>>(
      (Ref ref) =>
          ref.watch(recentlyOpenedOverrideProvider) ?? const <ScanDocument>[],
    );
