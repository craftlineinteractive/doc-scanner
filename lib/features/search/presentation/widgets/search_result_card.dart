import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/text_highlight.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../library/presentation/widgets/document_thumbnail.dart';
import '../../../app_lock/presentation/widgets/locked_document_placeholder.dart';
import '../../domain/search_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';

/// Card displaying a single matched folder, document, or OCR text hit.
class SearchResultCard extends ConsumerWidget {
  const SearchResultCard({
    super.key,
    required this.result,
    required this.queryText,
    required this.onTap,
    this.hideThumbnail = false,
  });

  final SearchResult result;
  final String queryText;
  final VoidCallback onTap;
  final bool hideThumbnail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String dateText = ref
        .watch(appDateFormatterProvider)
        .relativeDate(
          result.modifiedAt,
          now: ref.watch(libraryClockProvider)(),
        );
    final DocColors docColors = context.docColors;
    final Color cardBg = Theme.of(context).cardTheme.color ?? Colors.white;
    final Color textColor = Theme.of(context).colorScheme.onSurface;

    final String countUnit = result.isFolder
        ? (result.pageCount == 1 ? 'item' : 'items')
        : (result.pageCount == 1 ? 'page' : 'pages');

    return Container(
      decoration: BoxDecoration(borderRadius: AppRadii.roundedCard),
      child: Material(
        color: cardBg,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    if (result.isFolder)
                      Container(
                        width: 44,
                        height: 54,
                        decoration: BoxDecoration(
                          color: docColors.surfaceSubdued,
                          borderRadius: AppRadii.roundedMd,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Symbols.folder_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 24,
                        ),
                      )
                    else
                      SizedBox(
                        width: 44,
                        height: 54,
                        child: hideThumbnail
                            ? const LockedDocumentPlaceholder(iconSize: 20)
                            : DocumentThumbnail(
                                documentId: result.id,
                                modifiedAt: result.modifiedAt,
                                placeholder: MockDocumentPage(
                                  variant: result.variant,
                                  showPdfBadge: true,
                                ),
                              ),
                      ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          HighlightedText(
                            text: result.title,
                            query: queryText,
                            baseStyle: AppTypography.labelMd.copyWith(
                              color: textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${result.folderName} • $dateText • ${result.pageCount} $countUnit',
                            style: AppTypography.bodySm.copyWith(
                              color: context.mutedText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (hideThumbnail) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Locked document',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ] else if (result.snippet != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: docColors.surfaceSubdued,
                      borderRadius: AppRadii.roundedInput,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: HighlightedText(
                            text: result.snippet!,
                            query: queryText,
                            baseStyle: AppTypography.bodySm.copyWith(
                              color: textColor,
                              height: 1.4,
                            ),
                            highlightStyle: AppTypography.bodySm.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (result.matchPage != null) ...<Widget>[
                          const SizedBox(width: AppSpacing.sm),
                          StatusChip(
                            label: 'Page ${result.matchPage}',
                            variant: StatusChipVariant.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
