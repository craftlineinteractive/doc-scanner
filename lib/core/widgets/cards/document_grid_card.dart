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

/// Grid presentation card displaying a large document thumbnail preview and bottom metadata.
class DocumentGridCard extends StatelessWidget {
  const DocumentGridCard({
    super.key,
    required this.title,
    required this.dateText,
    required this.pageCount,
    this.thumbnail,
    this.onTap,
    this.onLongPress,
    this.onMoreTap,
    this.isSelecting = false,
    this.isSelected = false,
    this.variant = MockDocumentVariant.invoice,
    this.tags = const <Tag>[],
    this.hideThumbnail = false,
  });

  final String title;
  final String dateText;
  final int pageCount;
  final Widget? thumbnail;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMoreTap;
  final bool isSelecting;
  final bool isSelected;
  final MockDocumentVariant variant;
  final List<Tag> tags;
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Preview area
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      color: docColors.surfaceSubdued,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Center(
                        child: hideThumbnail
                            ? const SizedBox(
                                width: 56,
                                height: 72,
                                child: LockedDocumentPlaceholder(iconSize: 24),
                              )
                            : (thumbnail ??
                                MockDocumentPage(
                                  variant: variant,
                                  showBorder: true,
                                )),
                      ),
                    ),
                    if (isSelecting)
                      Positioned(
                        top: AppSpacing.xs,
                        left: AppSpacing.xs,
                        child: SelectionCheckCircle(isSelected: isSelected),
                      ),
                  ],
                ),
              ),

              // Bottom details
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: AppTypography.labelMd.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$pageCount pgs · $dateText',
                            style: AppTypography.bodySm.copyWith(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (tags.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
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
                                  Text(
                                    '+${tags.length - 2}',
                                    style: AppTypography.labelSm.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (onMoreTap != null)
                      IconCircleButton(
                        icon: const Icon(Symbols.more_vert_rounded),
                        iconColor: AppColors.textMuted,
                        onPressed: onMoreTap,
                        size: 32,
                        tooltip: 'Options',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
