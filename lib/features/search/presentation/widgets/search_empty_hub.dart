import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/document_list_card.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/search_scope.dart';

/// Search State 1 (focused and empty): recent searches, quick filters,
/// OCR search toggle, and recently opened documents.
class SearchEmptyHub extends StatelessWidget {
  const SearchEmptyHub({
    super.key,
    required this.recentSearches,
    required this.includeOcrText,
    required this.recentlyOpened,
    required this.onTapRecentTerm,
    required this.onClearRecent,
    required this.onSelectQuickFilter,
    required this.onToggleOcr,
    required this.onTapRecentDoc,
    this.referenceDate,
  });

  final List<String> recentSearches;
  final bool includeOcrText;
  final List<ScanDocument> recentlyOpened;
  final ValueChanged<String> onTapRecentTerm;
  final VoidCallback onClearRecent;
  final ValueChanged<SearchTypeFilter> onSelectQuickFilter;
  final ValueChanged<bool> onToggleOcr;
  final ValueChanged<ScanDocument> onTapRecentDoc;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color cardBg = Theme.of(context).cardTheme.color ?? Colors.white;
    final Color textColor = Theme.of(context).colorScheme.onSurface;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.md,
        AppSpacing.screenMargin,
        AppSpacing.xl,
      ),
      children: <Widget>[
        // Recent searches
        if (recentSearches.isNotEmpty) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Recent searches',
                  style: AppTypography.headlineSm.copyWith(color: textColor),
                ),
              ),
              TextActionButton(label: 'Clear', onPressed: onClearRecent),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: recentSearches.map((String term) {
              return ActionChip(
                label: Text(term),
                avatar: const Icon(Symbols.history_rounded, size: 16),
                backgroundColor: cardBg,
                side: BorderSide(color: docColors.hairline),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.roundedPill,
                ),
                onPressed: () => onTapRecentTerm(term),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        // Quick filters
        Text(
          'Quick filters',
          style: AppTypography.headlineSm.copyWith(color: textColor),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children:
              <_QuickFilterSpec>[
                const _QuickFilterSpec(
                  'Documents',
                  SearchTypeFilter.documents,
                  Symbols.description_rounded,
                ),
                const _QuickFilterSpec(
                  'Folders',
                  SearchTypeFilter.folders,
                  Symbols.folder_rounded,
                ),
                const _QuickFilterSpec(
                  'ID Cards',
                  SearchTypeFilter.idCards,
                  Symbols.badge_rounded,
                ),
                const _QuickFilterSpec(
                  'Text (OCR)',
                  SearchTypeFilter.textMatches,
                  Symbols.text_fields_rounded,
                ),
                const _QuickFilterSpec(
                  'Favourites',
                  SearchTypeFilter.favourites,
                  Symbols.star_rounded,
                ),
              ].map((_QuickFilterSpec spec) {
                return ActionChip(
                  avatar: Icon(
                    spec.icon,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  label: Text(spec.label),
                  backgroundColor: docColors.primaryTint,
                  side: BorderSide.none,
                  labelStyle: AppTypography.labelMd.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.roundedPill,
                  ),
                  onPressed: () => onSelectQuickFilter(spec.filter),
                );
              }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),

        // OCR toggle card
        Container(
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: AppRadii.roundedCard,
            border: Border.all(color: docColors.hairline),
            boxShadow: AppShadows.level1,
          ),
          clipBehavior: Clip.antiAlias,
          child: SettingsTile(
            title: 'Search inside scanned text (OCR)',
            icon: const Icon(Symbols.document_scanner_rounded),
            onTap: () => onToggleOcr(!includeOcrText),
            trailing: Switch.adaptive(
              value: includeOcrText,
              activeThumbColor: Colors.white,
              activeTrackColor: docColors.accentButton,
              onChanged: onToggleOcr,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Recently opened
        Text(
          'Recently opened',
          style: AppTypography.headlineSm.copyWith(color: textColor),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int i = 0; i < recentlyOpened.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          DocumentListCard(
            title: recentlyOpened[i].title,
            dateText: recentlyOpened[i].relativeDateText(
              referenceDate: referenceDate,
            ),
            pageCount: recentlyOpened[i].pageCount,
            isFavorite: recentlyOpened[i].isFavorite,
            isLocked: recentlyOpened[i].isLocked,
            isSynced: recentlyOpened[i].isSynced,
            thumbnail: MockDocumentPage(
              variant: recentlyOpened[i].thumbnailVariant,
              showPdfBadge: true,
            ),
            onTap: () => onTapRecentDoc(recentlyOpened[i]),
          ),
        ],
      ],
    );
  }
}

class _QuickFilterSpec {
  const _QuickFilterSpec(this.label, this.filter, this.icon);

  final String label;
  final SearchTypeFilter filter;
  final IconData icon;
}
