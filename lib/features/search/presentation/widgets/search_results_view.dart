import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../application/search_providers.dart';
import '../../domain/search_result.dart';
import '../../domain/search_scope.dart';
import 'search_result_card.dart';

/// Displays search result count, Filters trigger, live type filter chips, and
/// lazily built result cards.
class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    super.key,
    required this.uiState,
    required this.onSelectTypeFilter,
    required this.onOpenFilters,
    required this.onTapResult,
  });

  final SearchUiState uiState;
  final ValueChanged<SearchTypeFilter> onSelectTypeFilter;
  final VoidCallback onOpenFilters;
  final ValueChanged<SearchResult> onTapResult;

  static const List<MapEntry<SearchTypeFilter, String>> _chipDefs =
      <MapEntry<SearchTypeFilter, String>>[
        MapEntry(SearchTypeFilter.all, 'All'),
        MapEntry(SearchTypeFilter.documents, 'Documents'),
        MapEntry(SearchTypeFilter.textMatches, 'Text matches'),
        MapEntry(SearchTypeFilter.folders, 'Folders'),
        MapEntry(SearchTypeFilter.idCards, 'ID Cards'),
        MapEntry(SearchTypeFilter.favourites, 'Favourites'),
      ];

  @override
  Widget build(BuildContext context) {
    final SearchResponse response = uiState.response;
    final int visibleCount = response.results.length;
    final DocColors docColors = context.docColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            AppSpacing.xs,
            AppSpacing.sm,
            0,
          ),
          child: Row(
            children: <Widget>[
              Text(
                '$visibleCount ${visibleCount == 1 ? 'result' : 'results'}',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              TextActionButton(
                label: 'Filters',
                icon: const Icon(Symbols.tune_rounded),
                onPressed: onOpenFilters,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenMargin,
            ),
            children: _chipDefs
                .where((MapEntry<SearchTypeFilter, String> e) {
                  if (e.key == SearchTypeFilter.all) return true;
                  return response.countFor(e.key) > 0;
                })
                .map((MapEntry<SearchTypeFilter, String> entry) {
                  final int count = response.countFor(entry.key);
                  final bool selected = uiState.query.type == entry.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: Semantics(
                      selected: selected,
                      child: ChoiceChip(
                        label: Text('${entry.value} $count'),
                        selected: selected,
                        onSelected: (_) => onSelectTypeFilter(entry.key),
                        selectedColor: docColors.primaryTint,
                        backgroundColor: Theme.of(context).cardTheme.color,
                        side: BorderSide(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : docColors.hairline,
                        ),
                        labelStyle: AppTypography.labelMd.copyWith(
                          color: selected
                              ? (Theme.of(context).brightness == Brightness.dark
                                    ? AppColors.cameraAccentLight
                                    : AppColors.primary)
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.roundedPill,
                        ),
                      ),
                    ),
                  );
                })
                .toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.xs,
              AppSpacing.screenMargin,
              AppSpacing.xl,
            ),
            itemCount: response.results.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final SearchResult item = response.results[index];
              return SearchResultCard(
                result: item,
                queryText: uiState.query.text,
                onTap: () => onTapResult(item),
              );
            },
          ),
        ),
      ],
    );
  }
}
