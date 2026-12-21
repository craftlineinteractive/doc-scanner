import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../application/search_providers.dart';
import '../../domain/search_result.dart';
import '../../domain/search_scope.dart';
import '../sheets/search_filters_sheet.dart';
import '../widgets/search_empty_hub.dart';
import '../widgets/search_empty_illustration.dart';
import '../widgets/search_results_view.dart';

/// Global search screen supporting recent terms, quick filters, OCR toggle,
/// live debounced results with type chips, empty state, and filter sheet.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    this.initialState,
    this.initialQuery,
    this.initialOcr,
    this.initialFolderId,
  });

  /// Gallery preview override ('empty', 'results', 'noResults', 'filters').
  final String? initialState;
  final String? initialQuery;
  final bool? initialOcr;
  final String? initialFolderId;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    _focusNode = FocusNode();
    _syncInitialState();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialState != oldWidget.initialState ||
        widget.initialQuery != oldWidget.initialQuery ||
        widget.initialOcr != oldWidget.initialOcr) {
      _syncInitialState();
    }
  }

  void _syncInitialState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final SearchNotifier notifier = ref.read(searchProvider.notifier);

      if (widget.initialOcr != null) {
        notifier.setIncludeOcr(widget.initialOcr!);
      }
      if (widget.initialFolderId != null) {
        notifier.setFolderFilter(widget.initialFolderId);
      }

      if (widget.initialState == 'empty') {
        _controller.clear();
        notifier.clearSearch();
      } else if (widget.initialState == 'results') {
        final String q = widget.initialQuery ?? 'invoice';
        _controller.text = q;
        notifier.setTextImmediate(q);
      } else if (widget.initialState == 'noResults') {
        final String q = widget.initialQuery ?? 'xyzabc';
        _controller.text = q;
        notifier.setTextImmediate(q);
      } else if (widget.initialState == 'filters') {
        final String q = widget.initialQuery ?? 'invoice';
        _controller.text = q;
        notifier.setTextImmediate(q);
        SearchFiltersSheet.show(context);
      } else if (widget.initialQuery != null &&
          widget.initialQuery!.isNotEmpty) {
        notifier.setTextImmediate(widget.initialQuery!);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _runTerm(String term) {
    _controller.text = term;
    _controller.selection = TextSelection.collapsed(offset: term.length);
    ref.read(searchProvider.notifier).submitQuery(term);
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(searchProvider.notifier).clearSearch();
  }

  Future<void> _openResult(SearchResult result) async {
    if (result.isFolder) {
      context.push(AppRoutes.folderDetailPath(result.id));
      return;
    }
    final ScanDocument? doc = ref
        .read(libraryStoreProvider)
        .documents
        .where((ScanDocument d) => d.id == result.id)
        .firstOrNull;
    if (doc != null) {
      final bool ok = await requireDocumentUnlock(context, ref, doc);
      if (!ok || !mounted) return;
    }
    if (result.matchType == SearchMatchType.text && result.matchPage != null) {
      final int zeroBasedPage = (result.matchPage! - 1).clamp(0, 99);
      context.push(
        '${AppRoutes.savedViewer}?id=${result.id}&page=$zeroBasedPage',
      );
    } else {
      context.push('${AppRoutes.pageManager}?id=${result.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final SearchUiState uiState = ref.watch(searchProvider);
    final List<ScanDocument> recentlyOpened = ref.watch(
      recentlyOpenedDocsProvider,
    );
    final DocColors docColors = context.docColors;
    final Color surface = Theme.of(context).cardTheme.color ?? Colors.white;
    final bool hasText =
        _controller.text.isNotEmpty || uiState.query.text.isNotEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              color: surface,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  IconCircleButton(
                    icon: const Icon(Symbols.arrow_back_rounded),
                    tooltip: 'Back',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: AppSearchField(
                      controller: _controller,
                      focusNode: _focusNode,
                      autofocus:
                          widget.initialState == null ||
                          widget.initialState == 'empty',
                      hintText: 'Search documents, folders, text',
                      onChanged: (String val) {
                        setState(() {});
                        ref.read(searchProvider.notifier).setTextDebounced(val);
                      },
                      onSubmitted: (String val) =>
                          ref.read(searchProvider.notifier).submitQuery(val),
                      trailingAction: hasText
                          ? IconCircleButton(
                              icon: const Icon(Symbols.close_rounded),
                              iconColor: AppColors.textMuted,
                              size: 36,
                              tooltip: 'Clear search',
                              onPressed: () {
                                setState(() {});
                                _clearSearch();
                              },
                            )
                          : IconCircleButton(
                              icon: const Icon(Symbols.mic_rounded),
                              iconColor: AppColors.textMuted,
                              size: 36,
                              tooltip: 'Voice search',
                              onPressed: () => showStubNotice(
                                context,
                                StubKind.nativeFeature,
                                'Voice search',
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: docColors.hairline),
            Expanded(
              child: !uiState.query.isSearchActive
                  ? SearchEmptyHub(
                      recentSearches: uiState.recentSearches,
                      includeOcrText: uiState.query.includeOcrText,
                      recentlyOpened: recentlyOpened,
                      referenceDate: ref.watch(libraryClockProvider)(),
                      onTapRecentTerm: _runTerm,
                      onClearRecent: () => ref
                          .read(searchProvider.notifier)
                          .clearRecentSearches(),
                      onSelectQuickFilter: (SearchTypeFilter filter) => ref
                          .read(searchProvider.notifier)
                          .setTypeFilter(filter),
                      onToggleOcr: (bool val) =>
                          ref.read(searchProvider.notifier).setIncludeOcr(val),
                      onTapRecentDoc: (ScanDocument doc) =>
                          context.push('${AppRoutes.pageManager}?id=${doc.id}'),
                    )
                  : uiState.response.results.isEmpty
                  ? EmptyState(
                      showScanHints: false,
                      footerText: null,
                      illustration: const SearchEmptyIllustration(),
                      title: 'No results found',
                      description:
                          'Try a different keyword or turn on OCR text search',
                      action: PrimaryButton(
                        label: 'Clear search',
                        onPressed: _clearSearch,
                      ),
                    )
                  : SearchResultsView(
                      uiState: uiState,
                      onSelectTypeFilter: (SearchTypeFilter filter) => ref
                          .read(searchProvider.notifier)
                          .setTypeFilter(filter),
                      onOpenFilters: () => SearchFiltersSheet.show(context),
                      onTapResult: _openResult,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
