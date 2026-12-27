import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/chips/days_left_chip.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/trash_item.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/selection/selection_check_circle.dart';
import '../../../../core/theme/app_colors.dart';

/// Card row rendering either a deleted folder or document in the Trash list.
class TrashCard extends StatelessWidget {
  const TrashCard({
    super.key,
    required this.item,
    this.isSelecting = false,
    this.isSelected = false,
    required this.onTap,
    this.onLongPress,
    this.onOptionsTap,
  });

  final TrashItem item;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onOptionsTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final BoxDecoration decoration = isSelected
        ? BoxDecoration(
            color: docColors.surfaceSubdued,
            borderRadius: AppRadii.roundedCard,
          )
        : BoxDecoration(color: surface, borderRadius: AppRadii.roundedCard);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: AppRadii.roundedCard,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: decoration,
          child: Row(
            children: <Widget>[
              if (isSelecting) ...<Widget>[
                SelectionCheckCircle(isSelected: isSelected),
                const SizedBox(width: 12),
              ],
              _buildThumbnail(context),
              const SizedBox(width: 12),
              Expanded(
                child: isSelecting
                    ? _buildSelectingMetadata(context)
                    : _buildDefaultMetadata(context),
              ),
              if (!isSelecting && onOptionsTap != null)
                IconButton(
                  icon: Icon(Symbols.more_vert_rounded, size: 18, color: muted),
                  onPressed: onOptionsTap,
                  tooltip: 'Options',
                  splashRadius: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context) {
    if (item.isFolder) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: context.docColors.surfaceSubdued,
          borderRadius: AppRadii.roundedInput,
        ),
        child: Center(
          child: Icon(
            Symbols.folder_rounded,
            color: Theme.of(context).colorScheme.onSurface,
            size: 28,
          ),
        ),
      );
    }

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: context.docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedMd,
      ),
      padding: const EdgeInsets.all(4),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          MockDocumentPage(variant: item.variant, showBorder: false),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.white.withValues(alpha: 0.85),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                item.typeBadge,
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultMetadata(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final DocColors docColors = context.docColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          item.title,
          style: AppTypography.headlineSm.copyWith(color: onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          item.isFolder
              ? 'Folder, ${(item.itemCount ?? 0) + item.folderCount} items'
              : item.deletedLabel,
          style: AppTypography.bodySm.copyWith(color: muted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (!item.isFolder && item.pageCount != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedSm,
                ),
                child: Text(
                  '${item.pageCount} ${item.pageCount == 1 ? "page" : "pages"}',
                  style: AppTypography.bodySm.copyWith(
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                ),
              )
            else if (item.isFolder)
              Text(
                item.deletedLabel,
                style: AppTypography.bodySm.copyWith(color: muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            DaysLeftChip(daysRemaining: item.daysLeft),
          ],
        ),
      ],
    );
  }

  Widget _buildSelectingMetadata(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          item.title,
          style: AppTypography.headlineSm.copyWith(color: onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          item.isFolder
              ? 'Folder, ${(item.itemCount ?? 0) + item.folderCount} items'
              : '${item.shortDeletedLabel}${item.pageCount != null ? " • ${item.pageCount} ${item.pageCount == 1 ? "page" : "pages"}" : ""}',
          style: AppTypography.bodySm.copyWith(color: muted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        DaysLeftChip(daysRemaining: item.daysLeft),
      ],
    );
  }
}
