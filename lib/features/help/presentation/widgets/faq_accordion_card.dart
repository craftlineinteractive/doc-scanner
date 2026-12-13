import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/text_highlight.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../domain/faq.dart';

class FaqAccordionCard extends StatelessWidget {
  const FaqAccordionCard({
    super.key,
    required this.item,
    required this.isExpanded,
    required this.query,
    required this.onToggle,
  });

  final FaqItem item;
  final bool isExpanded;
  final String query;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      expanded: isExpanded,
      child: Material(
        color: colors.surface,
        borderRadius: AppRadii.roundedCard,
        child: InkWell(
          onTap: onToggle,
          borderRadius: AppRadii.roundedCard,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadii.roundedCard,
              border: Border.all(
                color: isExpanded ? colors.primary : doc.hairline,
              ),
              boxShadow: AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: HighlightedText(
                        text: item.question,
                        query: query,
                        baseStyle: AppTypography.headlineSm.copyWith(
                          color: colors.onSurface,
                        ),
                        highlightStyle: AppTypography.headlineSm.copyWith(
                          color: colors.primary,
                          backgroundColor: doc.primaryTint,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: reducedMotion
                          ? Duration.zero
                          : AppDurations.fast,
                      child: Icon(
                        Symbols.expand_more_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (isExpanded) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    item.answer,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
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

class HelpFooterCard extends StatelessWidget {
  const HelpFooterCard({
    super.key,
    required this.onContactUs,
    required this.onSendFeedback,
  });

  final VoidCallback onContactUs;
  final VoidCallback onSendFeedback;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: doc.hairline),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Still need help?',
            style: AppTypography.headlineSm.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Send us a question or report a problem.',
            style: AppTypography.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: 'Contact us',
                  onPressed: onContactUs,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SecondaryButton(
                  label: 'Send feedback',
                  onPressed: onSendFeedback,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
