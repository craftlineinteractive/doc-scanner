import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../annotation/presentation/widgets/document_overlay.dart';
import '../../domain/viewer_page.dart';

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
    Color filterColor = Theme.of(context).colorScheme.primary;

    if (page.filterLabel == 'Original') {
      filterIcon = Symbols.contrast_rounded;
      filterColor = muted;
    } else if (page.filterLabel == 'Vivid Light') {
      filterIcon = Symbols.filter_vintage_rounded;
      filterColor = muted;
    }

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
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
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        color: docColors.surfaceSubdued,
                        width: double.infinity,
                        height: double.infinity,
                        alignment: Alignment.center,
                        child: RotatedBox(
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
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.8,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$pageNumber',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: onMoreTap,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Symbols.more_vert_rounded,
                                  size: 14,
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
                          style: TextStyle(
                            fontSize: 13,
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
                                style: TextStyle(
                                  fontSize: 11,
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
