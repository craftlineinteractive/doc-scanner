import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../domain/pdf_source.dart';

/// Card displaying the currently selected PDF source and an optional Change CTA.
class PdfSourceCard extends StatelessWidget {
  const PdfSourceCard({
    super.key,
    required this.source,
    this.onChange,
    this.subtitleOverride,
  });

  final PdfSource source;
  final VoidCallback? onChange;
  final String? subtitleOverride;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
        boxShadow: isDark ? null : AppShadows.level1,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: docColors.primaryTint,
              borderRadius: AppRadii.roundedInput,
            ),
            child: Icon(
              Symbols.picture_as_pdf_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  source.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleOverride ?? source.summaryLabel,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (onChange != null)
            TextActionButton(label: 'Change', onPressed: onChange),
        ],
      ),
    );
  }
}
