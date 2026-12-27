import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/cards/document_grid_card.dart';
import '../../../../core/widgets/cards/document_list_card.dart';
import '../../../../core/widgets/chips/count_badge.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../library/presentation/widgets/document_thumbnail.dart';
import '../../../app_lock/application/app_lock_providers.dart';
import '../../../app_lock/domain/document_lock_rules.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../tags/domain/tag.dart';
import '../../application/home_providers.dart';
import '../../application/sort_providers.dart';
import '../../domain/sort_option.dart';
import '../sheets/document_options_sheet.dart';
import '../sheets/sort_sheet.dart';
import 'home_empty_hint.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../settings/domain/app_date_formatter.dart';

/// Documents section displaying document collection in list or grid layout.
class HomeDocumentsSection extends ConsumerWidget {
  const HomeDocumentsSection({
    super.key,
    required this.documents,
    required this.viewMode,
    this.isSelecting = false,
    this.selectedIds = const <String>{},
    this.onToggleSelectDoc,
    this.onLongPressDoc,
    this.onMoreTapDoc,
    this.showTags = false,
    this.tagsById = const <String, Tag>{},
    this.activeTag,
    this.onClearTagFilter,
    this.recentHidden = false,
    this.onShowRecent,
    this.totalCount,
    this.onViewAll,
  });

  final List<ScanDocument> documents;
  final HomeViewMode viewMode;
  final bool isSelecting;
  final Set<String> selectedIds;
  final ValueChanged<ScanDocument>? onToggleSelectDoc;
  final ValueChanged<ScanDocument>? onLongPressDoc;
  final ValueChanged<ScanDocument>? onMoreTapDoc;
  final bool showTags;
  final Map<String, Tag> tagsById;
  final Tag? activeTag;
  final VoidCallback? onClearTagFilter;
  final bool recentHidden;
  final VoidCallback? onShowRecent;
  final int? totalCount;
  final VoidCallback? onViewAll;

  List<Tag> _docTags(ScanDocument doc) {
    if (!showTags || doc.tagIds.isEmpty) return const <Tag>[];
    return doc.tagIds
        .map((String id) => tagsById[id])
        .whereType<Tag>()
        .toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime now = ref.watch(libraryClockProvider)();
    final AppDateFormatter dates = ref.watch(appDateFormatterProvider);

    if (recentHidden) {
      return Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: AppRadii.roundedCard,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Recent documents are hidden',
              style: AppTypography.bodyMd.copyWith(color: context.mutedText),
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextActionButton(
                label: 'Show recent documents',
                onPressed: onShowRecent ?? () {},
              ),
            ),
          ],
        ),
      );
    }

    final bool hasPin = ref.watch(pinVaultProvider).hasPin;
    final Set<String> sessionUnlocked = ref.watch(
      sessionUnlockedDocumentsProvider,
    );
    final SortOption sortOption = ref.watch(homeSortProvider);
    final String headerTitle = activeTag != null
        ? '${AppStrings.documents} · ${activeTag!.name}'
        : AppStrings.documents;
    final int allCount = totalCount ?? documents.length;
    final bool showFooter = allCount > documents.length;
    // All documents has no tag filter, so it cannot show "all" of these.
    final bool canViewAll = activeTag == null && onViewAll != null;
    final TextStyle footerStyle = AppTypography.bodyMd.copyWith(
      fontWeight: FontWeight.w600,
      color: canViewAll ? context.docColors.link : context.mutedText,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      headerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  CountBadge(count: allCount),
                  if (activeTag != null && onClearTagFilter != null)
                    IconButton(
                      tooltip: 'Clear tag filter',
                      onPressed: onClearTagFilter,
                      icon: const Icon(Symbols.close_rounded, size: 18),
                    ),
                ],
              ),
            ),
            // Date sort chip
            Material(
              color: Theme.of(context).cardTheme.color,
              shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedPill),
              child: InkWell(
                onTap: () => SortSheet.showForHome(context, ref),
                borderRadius: AppRadii.roundedPill,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        sortOption.shortLabel,
                        style: AppTypography.labelMd.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Symbols.expand_more_rounded,
                        size: 16,
                        color: context.mutedText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Collection representation
        if (documents.isEmpty && activeTag != null)
          EmptyState(
            illustration: Icon(
              Symbols.label_off_rounded,
              size: 48,
              color: context.mutedText,
            ),
            title: 'No documents with this tag',
            description: 'Try clearing the filter or tagging more scans.',
            showScanHints: false,
            action: SizedBox(
              width: 160,
              child: PrimaryButton(
                label: 'Clear filter',
                onPressed: onClearTagFilter,
              ),
            ),
          )
        else if (documents.isEmpty)
          const HomeEmptyHint()
        else if (viewMode == HomeViewMode.list)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: documents.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final ScanDocument doc = documents[index];
              final bool isSelected = selectedIds.contains(doc.id);
              final bool hideThumb = !thumbnailVisible(
                isLocked: doc.isLocked,
                hasPin: hasPin,
                isSessionUnlocked: sessionUnlocked.contains(doc.id),
              );
              return DocumentListCard(
                title: doc.title,
                dateText: dates.relativeDate(doc.modifiedAt, now: now),
                pageCount: doc.pageCount,
                isFavorite: doc.isFavorite,
                isLocked: doc.isLocked,
                isSynced: doc.isSynced,
                isSelecting: isSelecting,
                isSelected: isSelected,
                hideThumbnail: hideThumb,
                tags: _docTags(doc),
                thumbnail: DocumentThumbnail(
                  documentId: doc.id,
                  modifiedAt: doc.modifiedAt,
                  placeholder: MockDocumentPage(
                    variant: doc.thumbnailVariant,
                    showPdfBadge: true,
                  ),
                ),
                onTap: () async {
                  if (isSelecting) {
                    onToggleSelectDoc?.call(doc);
                    return;
                  }
                  final bool ok = await requireDocumentUnlock(
                    context,
                    ref,
                    doc,
                  );
                  if (ok && context.mounted) {
                    context.push('${AppRoutes.pageManager}?id=${doc.id}');
                  }
                },
                onLongPress: onLongPressDoc == null
                    ? null
                    : () => onLongPressDoc!(doc),
                onMoreTap: isSelecting
                    ? null
                    : () {
                        if (onMoreTapDoc != null) {
                          onMoreTapDoc!(doc);
                        } else {
                          DocumentOptionsSheet.show(context, document: doc);
                        }
                      },
              );
            },
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: documents.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (BuildContext context, int index) {
              final ScanDocument doc = documents[index];
              final bool isSelected = selectedIds.contains(doc.id);
              final bool hideThumb = !thumbnailVisible(
                isLocked: doc.isLocked,
                hasPin: hasPin,
                isSessionUnlocked: sessionUnlocked.contains(doc.id),
              );
              return DocumentGridCard(
                title: doc.title,
                dateText: dates.relativeDate(doc.modifiedAt, now: now),
                pageCount: doc.pageCount,
                isSelecting: isSelecting,
                isSelected: isSelected,
                hideThumbnail: hideThumb,
                variant: doc.thumbnailVariant,
                tags: _docTags(doc),
                thumbnail: DocumentThumbnail(
                  documentId: doc.id,
                  modifiedAt: doc.modifiedAt,
                  placeholder: MockDocumentPage(
                    variant: doc.thumbnailVariant,
                    showPdfBadge: true,
                  ),
                ),
                onTap: () async {
                  if (isSelecting) {
                    onToggleSelectDoc?.call(doc);
                    return;
                  }
                  final bool ok = await requireDocumentUnlock(
                    context,
                    ref,
                    doc,
                  );
                  if (ok && context.mounted) {
                    context.push('${AppRoutes.pageManager}?id=${doc.id}');
                  }
                },
                onLongPress: onLongPressDoc == null
                    ? null
                    : () => onLongPressDoc!(doc),
                onMoreTap: isSelecting
                    ? null
                    : () {
                        if (onMoreTapDoc != null) {
                          onMoreTapDoc!(doc);
                        } else {
                          DocumentOptionsSheet.show(context, document: doc);
                        }
                      },
              );
            },
          ),
        if (showFooter) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: canViewAll
                ? TextButton(
                    onPressed: onViewAll,
                    child: Text(
                      'Showing ${documents.length} of $allCount documents · View all',
                      textAlign: TextAlign.center,
                      style: footerStyle,
                    ),
                  )
                : Text(
                    'Showing ${documents.length} of $allCount documents',
                    textAlign: TextAlign.center,
                    style: footerStyle,
                  ),
          ),
        ],
      ],
    );
  }
}
