import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/labelled_dual_pill_fab.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/chips/app_choice_chip.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';

/// In-document search and OCR highlight view matching Frame 3.
class PageManagerSearchView extends StatefulWidget {
  const PageManagerSearchView({
    super.key,
    this.initialQuery = 'Invoice',
    required this.onClose,
    required this.onJumpToPage,
    required this.onOpenPdf,
  });

  final String initialQuery;
  final VoidCallback onClose;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback onOpenPdf;

  @override
  State<PageManagerSearchView> createState() => _PageManagerSearchViewState();
}

class _PageManagerSearchViewState extends State<PageManagerSearchView> {
  late final TextEditingController _controller;
  int _selectedFilter = 0; // 0 = All, 1 = Pg 1, 2 = Pg 3

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Top search bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      IconCircleButton(
                        icon: const Icon(
                          Symbols.arrow_back_ios_new_rounded,
                          size: 20,
                        ),
                        backgroundColor: surface,
                        tooltip: 'Back',
                        onPressed: widget.onClose,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppSearchField(
                          controller: _controller,
                          hintText: 'Search in document...',
                          trailingAction: IconCircleButton(
                            icon: const Icon(Symbols.close_rounded, size: 18),
                            size: 32,
                            tooltip: 'Clear',
                            onPressed: () {
                              _controller.clear();
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Filter row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Text(
                          '2 occurrences in 2 pages',
                          style: AppTypography.bodySm.copyWith(
                            color: context.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                        AppChoiceChip(
                          label: 'All (2)',
                          selected: _selectedFilter == 0,
                          onTap: () => setState(() => _selectedFilter = 0),
                        ),
                        const SizedBox(width: 6),
                        AppChoiceChip(
                          label: 'Pg 1 (1)',
                          selected: _selectedFilter == 1,
                          onTap: () => setState(() => _selectedFilter = 1),
                        ),
                        const SizedBox(width: 6),
                        AppChoiceChip(
                          label: 'Pg 3 (1)',
                          selected: _selectedFilter == 2,
                          onTap: () => setState(() => _selectedFilter = 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search Results Feed with Readiness Banner
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: <Widget>[
                  // Instant PDF Readiness Banner
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: AppRadii.roundedCard,
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: context.docColors.accentButton,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Symbols.check_circle_rounded,
                              color: context.docColors.onAccent,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'PDF Ready (1.8 MB)',
                                style: AppTypography.labelSm.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              Text(
                                'Standard ISO-32000 PDF/A-1b',
                                style: AppTypography.bodySm.copyWith(
                                  color: context.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: widget.onOpenPdf,
                          child: Text('Open PDF', style: AppTypography.bodySm),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(
                            Symbols.share_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () => showAppSnackbar(
                            context: context,
                            message: 'Sharing ISO-32000 PDF...',
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_selectedFilter == 0 || _selectedFilter == 1) ...<Widget>[
                    _SearchResultCard(
                      pageLabel: 'Page 1 Match',
                      matchBadge: '100% OCR Match',
                      pageNumber: 1,
                      thumbnailBadgeText: 'INVOICE #4092',
                      thumbnailBottomText: '\$1,450.00',
                      snippetPrefix: '“OFFICIAL ',
                      highlightTerm: 'INVOICE',
                      snippetSuffix: ' SUMMARY #4092”',
                      subtext: 'Detected in top metadata header:',
                      onJump: () => widget.onJumpToPage(0),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_selectedFilter == 0 || _selectedFilter == 2) ...<Widget>[
                    _SearchResultCard(
                      pageLabel: 'Page 3 Match',
                      matchBadge: 'Table Line 4',
                      pageNumber: 3,
                      thumbnailBadgeText: 'REF: INVOICE-2026',
                      thumbnailBottomText: null,
                      snippetPrefix: '“CROSS-REF: ',
                      highlightTerm: 'INVOICE',
                      snippetSuffix: ' #INV-2026-B”',
                      subtext: 'Cross-referenced item string:',
                      onJump: () => widget.onJumpToPage(2),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: LabelledDualPillFab(
        onScanPageTap: () => context.push(AppRoutes.camera),
        onImportTap: () => showAppSnackbar(
          context: context,
          message: 'Select image or document to import',
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({
    required this.pageLabel,
    required this.matchBadge,
    required this.pageNumber,
    required this.thumbnailBadgeText,
    required this.thumbnailBottomText,
    required this.snippetPrefix,
    required this.highlightTerm,
    required this.snippetSuffix,
    required this.subtext,
    required this.onJump,
  });

  final String pageLabel;
  final String matchBadge;
  final int pageNumber;
  final String thumbnailBadgeText;
  final String? thumbnailBottomText;
  final String snippetPrefix;
  final String highlightTerm;
  final String snippetSuffix;
  final String subtext;
  final VoidCallback onJump;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Miniature Mock Document Preview
          _ThumbnailPreview(
            pageNumber: pageNumber,
            highlightText: thumbnailBadgeText,
            bottomText: thumbnailBottomText,
          ),
          const SizedBox(width: 14),

          // Match details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        pageLabel,
                        style: AppTypography.headlineSm.copyWith(
                          color: onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: docColors.successTint,
                          borderRadius: AppRadii.roundedSm,
                        ),
                        child: Text(
                          matchBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSm.copyWith(
                            color: docColors.successText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtext,
                  style: AppTypography.bodySm.copyWith(color: muted),
                ),
                const SizedBox(height: 6),

                // Highlight snippet pill
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: docColors.surfaceSubdued,
                    borderRadius: AppRadii.roundedMd,
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: AppTypography.bodySm.copyWith(color: onSurface),
                      children: <TextSpan>[
                        TextSpan(text: snippetPrefix),
                        TextSpan(
                          text: highlightTerm,
                          style: const TextStyle(
                            backgroundColor: AppColors.goldTint,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(text: snippetSuffix),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Action row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: InkWell(
                        onTap: onJump,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                'Jump to line',
                                style: AppTypography.labelSm.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Symbols.arrow_forward_rounded,
                              size: 14,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Symbols.crop_free_rounded,
                        size: 18,
                        color: context.mutedText,
                      ),
                      onPressed: onJump,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbnailPreview extends StatelessWidget {
  const _ThumbnailPreview({
    required this.pageNumber,
    required this.highlightText,
    this.bottomText,
  });

  final int pageNumber;
  final String highlightText;
  final String? bottomText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 116,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubdued,
        borderRadius: AppRadii.roundedInput,
      ),
      padding: const EdgeInsets.all(6),
      child: Stack(
        children: <Widget>[
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadii.roundedMd,
            ),
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldTint,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        highlightText,
                        style: AppTypography.labelSm.copyWith(
                          fontSize: 9,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 3,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      height: 3,
                      width: 36,
                      decoration: BoxDecoration(
                        color: AppColors.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
                if (bottomText != null)
                  Text(
                    bottomText!,
                    style: AppTypography.labelSm.copyWith(
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            top: 2,
            left: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                borderRadius: AppRadii.roundedSm,
              ),
              child: Text(
                'Pg $pageNumber',
                style: AppTypography.labelSm.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
