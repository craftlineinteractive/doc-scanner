import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../features/app_lock/presentation/widgets/locked_document_placeholder.dart';
import '../../../features/tags/domain/tag.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';
import '../chips/tag_chip.dart';
import '../mock/mock_document_page.dart';
import '../selection/selection_check_circle.dart';

/// Primary list card representing a scanned document with thumbnail, metadata, and quick actions.
class DocumentListCard extends StatelessWidget {
  const DocumentListCard({
    super.key,
    required this.title,
    required this.dateText,
    required this.pageCount,
    this.thumbnail,
    this.onTap,
    this.onLongPress,
    this.onMoreTap,
    this.isFavorite = false,
    this.isLocked = false,
    this.isSynced = false,
    this.isSelecting = false,
    this.isSelected = false,
    this.documentVariant = MockDocumentVariant.invoice,
    this.tags = const <Tag>[],
    this.onFavoriteTap,
    this.hideThumbnail = false,
  });

  final String title;
  final String dateText;
  final int pageCount;
  final Widget? thumbnail;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMoreTap;
  final bool isFavorite;
  final bool isLocked;
  final bool isSynced;
  final bool isSelecting;
  final bool isSelected;
  final MockDocumentVariant documentVariant;
  final List<Tag> tags;
  final VoidCallback? onFavoriteTap;
  final bool hideThumbnail;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? docColors.primaryTint
            : Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : docColors.hairline,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: AppShadows.level1,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.roundedCard,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                if (isSelecting) ...<Widget>[
                  SelectionCheckCircle(isSelected: isSelected),
                  const SizedBox(width: AppSpacing.md),
                ],
                // Document thumbnail
                SizedBox(
                  width: 44,
                  height: 56,
                  child: hideThumbnail
                      ? const LockedDocumentPlaceholder(iconSize: 20)
                      : (thumbnail ??
                          MockDocumentPage(
                            variant: documentVariant,
                            showBorder: true,
                          )),
                ),
                const SizedBox(width: AppSpacing.md),

                // Title & metadata details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppTypography.headlineSm.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: docColors.primaryTint,
                              borderRadius: AppRadii.roundedPill,
                            ),
                            child: Text(
                              '$pageCount ${pageCount == 1 ? 'page' : 'pages'}',
                              style: AppTypography.labelSm.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              '· $dateText',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isFavorite) ...<Widget>[
                            const SizedBox(width: 4),
                            Icon(
                              Symbols.star_rounded,
                              size: 14,
                              color: docColors.gold,
                            ),
                          ],
                          if (isLocked) ...<Widget>[
                            const SizedBox(width: 4),
                            const Icon(
                              Symbols.lock_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                          ],
                          if (isSynced) ...<Widget>[
                            const SizedBox(width: 4),
                            Icon(
                              Symbols.cloud_done_rounded,
                              size: 14,
                              color: docColors.success,
                            ),
                          ],
                        ],
                      ),
                      if (tags.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: <Widget>[
                            for (final Tag t in tags.take(2))
                              TagChip(
                                name: t.name,
                                colorKey: t.colorKey,
                                size: TagChipSize.small,
                              ),
                            if (tags.length > 2)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: docColors.surfaceSubdued,
                                  borderRadius: AppRadii.roundedPill,
                                  border: Border.all(color: docColors.hairline),
                                ),
                                child: Text(
                                  '+${tags.length - 2}',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Trailing context action
                if (onFavoriteTap != null && !isSelecting)
                  IconCircleButton(
                    icon: Icon(
                      isFavorite
                          ? Symbols.star_rounded
                          : Symbols.star_outline_rounded,
                      fill: isFavorite ? 1 : 0,
                    ),
                    iconColor: isFavorite
                        ? docColors.gold
                        : AppColors.textMuted,
                    onPressed: onFavoriteTap,
                    size: 40,
                    tooltip: isFavorite
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                  ),
                if (onMoreTap != null)
                  IconCircleButton(
                    icon: const Icon(Symbols.more_vert_rounded),
                    iconColor: AppColors.textMuted,
                    onPressed: onMoreTap,
                    size: 40,
                    tooltip: 'Options',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
