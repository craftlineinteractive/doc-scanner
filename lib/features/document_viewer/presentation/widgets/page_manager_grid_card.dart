import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../annotation/presentation/widgets/document_overlay.dart';
import '../../domain/viewer_page.dart';
import 'page_picture_view.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';

/// 2-column grid card displaying document page thumbnail with badge, caption, and filter label.
class PageManagerGridCard extends StatelessWidget {
  const PageManagerGridCard({
    super.key,
    required this.page,
    required this.pageNumber,
    required this.onTap,
    required this.onMoreTap,
    this.documentId = 'doc_multi_4',
    this.totalPages = 1,
  });

  final ViewerPage page;
  final int pageNumber;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;
  final String documentId;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    IconData filterIcon = Symbols.auto_fix_high_rounded;
    Color filterColor = onSurface;

    if (page.filterLabel == 'Original') {
      filterIcon = Symbols.contrast_rounded;
      filterColor = muted;
    } else if (page.filterLabel == 'Vivid Light') {
      filterIcon = Symbols.filter_vintage_rounded;
      filterColor = muted;
    }

    return Material(
      color: surface,
      borderRadius: AppRadii.roundedCard,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedCard,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Thumbnail Container
              Expanded(
                child: Stack(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: AppRadii.roundedMd,
                      child: Container(
                        color: docColors.surfaceSubdued,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: Alignment.center,
                        child: page.picture != null
                            ? PagePictureView(
                                picture: page.picture!,
                                label: 'Page $pageNumber',
                                pixelWidth: 480,
                              )
                            : RotatedBox(
                                quarterTurns: page.rotationQuarterTurns,
                                child: ColorFiltered(
                                  colorFilter:
                                      page.filter.colorFilter ??
                                      const ColorFilter.mode(
                                        Colors.transparent,
                                        BlendMode.dst,
                                      ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: <Widget>[
                                      MockDocumentPage(
                                        variant: page.variant,
                                        aspectRatio: 0.707,
                                        showBorder: false,
                                      ),
                                      Positioned.fill(
                                        child: DocumentOverlay(
                                          documentId: documentId,
                                          pageIndex: pageNumber - 1,
                                          totalPages: totalPages,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),

                    // Top Right Badges (Page Number & More)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.8,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$pageNumber',
                                style: AppTypography.labelSm.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: onMoreTap,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(
                                  Symbols.more_vert_rounded,
                                  size: 16,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Caption Area
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Page $pageNumber',
                          style: AppTypography.bodySm.copyWith(
                            fontWeight: FontWeight.w700,
                            color: onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: <Widget>[
                            Icon(filterIcon, size: 12, color: filterColor),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                page.filterLabel,
                                style: AppTypography.bodySm.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: filterColor,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Symbols.drag_indicator_rounded, size: 18, color: muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
