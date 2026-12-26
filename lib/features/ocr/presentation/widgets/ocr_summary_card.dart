import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/ocr_result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';

/// Collapsible thumbnail card with expandable original document preview.
class OcrSummaryCard extends StatelessWidget {
  const OcrSummaryCard({
    super.key,
    required this.result,
    required this.isExpanded,
    required this.onToggleExpand,
    this.languageName,
    this.onLanguageTap,
  });

  final OcrResult result;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final String? languageName;
  final VoidCallback? onLanguageTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: onToggleExpand,
            borderRadius: AppRadii.roundedCard,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: <Widget>[
                  // Thumbnail preview box
                  Container(
                    width: 48,
                    height: 56,
                    decoration: BoxDecoration(
                      color: docColors.surfaceSubdued,
                      borderRadius: AppRadii.roundedMd,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Container(
                          width: 32,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: AppRadii.roundedSm,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Container(
                                height: 2,
                                width: double.infinity,
                                color: Colors.black26,
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 2,
                                width: 16,
                                color: Colors.black12,
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 2,
                                width: double.infinity,
                                color: Colors.black12,
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.65),
                            padding: const EdgeInsets.symmetric(vertical: 1),
                            child: Text(
                              result.documentTag,
                              style: AppTypography.labelSm.copyWith(
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Metadata Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                result.title,
                                style: AppTypography.bodySm.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: docColors.successTint,
                                borderRadius: AppRadii.roundedSm,
                              ),
                              child: Text(
                                result.accuracyLabel,
                                style: AppTypography.labelSm.copyWith(
                                  color: docColors.successText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              '${result.pageCount} ${result.pageCount == 1 ? 'page' : 'pages'} • ',
                              style: AppTypography.bodySm.copyWith(
                                color: muted,
                              ),
                            ),
                            Semantics(
                              button: true,
                              label:
                                  'OCR language ${languageName ?? result.language}, tap to change',
                              child: InkWell(
                                onTap: onLanguageTap,
                                borderRadius: AppRadii.roundedSm,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                    horizontal: 2,
                                  ),
                                  child: Text(
                                    languageName ?? result.language,
                                    style: AppTypography.labelSm.copyWith(
                                      color: context.docColors.link,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              ' • Tap to preview original',
                              style: AppTypography.bodySm.copyWith(
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Expand / Collapse Chevron
                  Icon(
                    isExpanded
                        ? Symbols.keyboard_arrow_up_rounded
                        : Symbols.keyboard_arrow_down_rounded,
                    color: muted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // Animated expanded original document preview
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  const SizedBox(
                    height: 220,
                    child: MockDocumentPage(
                      variant: MockDocumentVariant.invoice,
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }
}
