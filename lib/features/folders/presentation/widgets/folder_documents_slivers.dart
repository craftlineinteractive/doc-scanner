import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../features/app_lock/application/app_lock_providers.dart';
import '../../../../features/app_lock/domain/document_lock_rules.dart';
import '../../../../features/app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../../features/tags/domain/tag.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/cards/document_grid_card.dart';
import '../../../../core/widgets/cards/document_list_card.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../library/presentation/widgets/document_thumbnail.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/domain/sort_option.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../settings/domain/app_date_formatter.dart';

/// Sort chip + view-mode toggle bar used inside [FolderDetailScreen].
class FolderControlsRow extends StatelessWidget {
  const FolderControlsRow({
    super.key,
    required this.sortOption,
    required this.viewMode,
    required this.onSortTap,
    required this.onViewModeToggle,
  });

  final SortOption sortOption;
  final HomeViewMode viewMode;
  final VoidCallback onSortTap;
  final VoidCallback onViewModeToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Material(
          color: Theme.of(context).cardTheme.color,
          shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedPill),
          child: InkWell(
            onTap: onSortTap,
            borderRadius: AppRadii.roundedPill,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    sortOption.shortLabel,
                    style: AppTypography.labelSm.copyWith(
                      color: context.mutedText,
                      fontWeight: FontWeight.w500,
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
        IconCircleButton(
          icon: Icon(
            viewMode == HomeViewMode.list
                ? Symbols.grid_view_rounded
                : Symbols.view_list_rounded,
          ),
          tooltip: viewMode == HomeViewMode.list
              ? 'Switch to grid view'
              : 'Switch to list view',
          onPressed: onViewModeToggle,
        ),
      ],
    );
  }
}

/// Lazy sliver list or 2-column grid of documents inside a folder.
class FolderDocumentsSliver extends ConsumerWidget {
  const FolderDocumentsSliver({
    super.key,
    required this.docs,
    required this.viewMode,
    required this.onMoreTap,
    this.isSelecting = false,
    this.selectedIds = const <String>{},
    this.onLongPressDoc,
    this.onToggleSelectDoc,
    this.onFavoriteTap,
    this.tagsById = const <String, Tag>{},
    this.showTags = false,
  });

  final List<ScanDocument> docs;
  final HomeViewMode viewMode;
  final ValueChanged<ScanDocument> onMoreTap;
  final bool isSelecting;
  final Set<String> selectedIds;
  final ValueChanged<ScanDocument>? onLongPressDoc;
  final ValueChanged<ScanDocument>? onToggleSelectDoc;
  final ValueChanged<ScanDocument>? onFavoriteTap;
  final Map<String, Tag> tagsById;
  final bool showTags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hasPin = ref.watch(pinVaultProvider).hasPin;
    final Set<String> sessionUnlocked = ref.watch(
      sessionUnlockedDocumentsProvider,
    );
    final DateTime now = ref.watch(libraryClockProvider)();
    final AppDateFormatter dates = ref.watch(appDateFormatterProvider);
    if (viewMode == HomeViewMode.list) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          0,
          AppSpacing.screenMargin,
          108,
        ),
        sliver: SliverList.separated(
          itemCount: docs.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (BuildContext context, int index) {
            final ScanDocument doc = docs[index];
            final bool hideThumb = !thumbnailVisible(
              isLocked: doc.isLocked,
              hasPin: hasPin,
              isSessionUnlocked: sessionUnlocked.contains(doc.id),
            );
            final List<Tag> docTags = showTags
                ? <Tag>[
                    for (final String id in doc.tagIds)
                      if (tagsById.containsKey(id)) tagsById[id]!,
                  ]
                : const <Tag>[];
            return DocumentListCard(
              title: doc.title,
              dateText: dates.relativeDate(doc.modifiedAt, now: now),
              pageCount: doc.pageCount,
              isFavorite: doc.isFavorite,
              isLocked: doc.isLocked,
              isSynced: doc.isSynced,
              isSelecting: isSelecting,
              isSelected: selectedIds.contains(doc.id),
              hideThumbnail: hideThumb,
              tags: docTags,
              onFavoriteTap: onFavoriteTap == null
                  ? null
                  : () => onFavoriteTap!(doc),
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
                final bool ok = await requireDocumentUnlock(context, ref, doc);
                if (ok && context.mounted) {
                  context.push('${AppRoutes.pageManager}?id=${doc.id}');
                }
              },
              onLongPress: onLongPressDoc == null
                  ? null
                  : () => onLongPressDoc!(doc),
              onMoreTap: isSelecting ? null : () => onMoreTap(doc),
            );
          },
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        0,
        AppSpacing.screenMargin,
        108,
      ),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.78,
        ),
        itemCount: docs.length,
        itemBuilder: (BuildContext context, int index) {
          final ScanDocument doc = docs[index];
          final bool hideThumb = !thumbnailVisible(
            isLocked: doc.isLocked,
            hasPin: hasPin,
            isSessionUnlocked: sessionUnlocked.contains(doc.id),
          );
          final List<Tag> docTags = showTags
              ? <Tag>[
                  for (final String id in doc.tagIds)
                    if (tagsById.containsKey(id)) tagsById[id]!,
                ]
              : const <Tag>[];
          return DocumentGridCard(
            title: doc.title,
            dateText: dates.relativeDate(doc.modifiedAt, now: now),
            pageCount: doc.pageCount,
            isSelecting: isSelecting,
            isSelected: selectedIds.contains(doc.id),
            hideThumbnail: hideThumb,
            variant: doc.thumbnailVariant,
            tags: docTags,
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
              final bool ok = await requireDocumentUnlock(context, ref, doc);
              if (ok && context.mounted) {
                context.push('${AppRoutes.pageManager}?id=${doc.id}');
              }
            },
            onLongPress: onLongPressDoc == null
                ? null
                : () => onLongPressDoc!(doc),
            onMoreTap: isSelecting ? null : () => onMoreTap(doc),
          );
        },
      ),
    );
  }
}
