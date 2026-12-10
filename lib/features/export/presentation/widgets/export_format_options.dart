import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../application/export_options_provider.dart';
import '../../domain/export_estimator.dart';
import '../../domain/export_format.dart';
import '../../domain/export_options.dart';
import 'export_choice_chips.dart';
import 'export_media_options.dart';

/// Delegates format-specific configuration widgets inside [ExportSheet].
class ExportFormatOptions extends StatelessWidget {
  const ExportFormatOptions({
    super.key,
    required this.draft,
    required this.isPremium,
    required this.onPageSizeChanged,
    required this.onQualityChanged,
    required this.onOrientationChanged,
    required this.onMarginChanged,
    required this.onPasswordToggle,
    required this.onSearchableToggle,
    required this.onResolutionChanged,
    required this.onImageQualityChanged,
    required this.onMergeLongImageToggle,
    required this.onSeparatorsToggle,
    required this.onUpgradeTap,
  });

  final ExportDraftState draft;
  final bool isPremium;
  final ValueChanged<ExportPageSize> onPageSizeChanged;
  final ValueChanged<ExportQuality> onQualityChanged;
  final ValueChanged<ExportOrientation> onOrientationChanged;
  final ValueChanged<ExportMargin> onMarginChanged;
  final ValueChanged<bool> onPasswordToggle;
  final ValueChanged<bool> onSearchableToggle;
  final ValueChanged<ExportResolution> onResolutionChanged;
  final ValueChanged<int> onImageQualityChanged;
  final ValueChanged<bool> onMergeLongImageToggle;
  final ValueChanged<bool> onSeparatorsToggle;
  final VoidCallback onUpgradeTap;

  @override
  Widget build(BuildContext context) {
    final ExportOptions options = draft.options;
    final int pages = draft.document.pageCount;

    if (options.format == ExportFormat.jpg ||
        options.format == ExportFormat.png) {
      return ImageExportOptionsSection(
        options: options,
        pageCount: pages,
        onResolutionChanged: onResolutionChanged,
        onImageQualityChanged: onImageQualityChanged,
        onMergeLongImageToggle: onMergeLongImageToggle,
      );
    }

    if (options.format == ExportFormat.txt ||
        options.format == ExportFormat.word) {
      return TextAndWordOptionsSection(
        options: options,
        isPremium: isPremium,
        onSeparatorsToggle: onSeparatorsToggle,
        onUpgradeTap: onUpgradeTap,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExportChipGroup<ExportPageSize>(
          title: 'Page size',
          options: ExportPageSize.values,
          selected: options.pageSize,
          labelBuilder: (s) => s.label,
          onSelected: onPageSizeChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        ExportChipGroup<ExportQuality>(
          title: 'Quality',
          options: ExportQuality.values,
          selected: options.quality,
          labelBuilder: (q) {
            final String est = formatEstimatedSize(
              estimateSizeMb(pages, options.copyWith(quality: q)),
            );
            return '${q.label} · $est';
          },
          onSelected: onQualityChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        ExportChipGroup<ExportOrientation>(
          title: 'Orientation',
          options: ExportOrientation.values,
          selected: options.orientation,
          labelBuilder: (o) => o.label,
          onSelected: onOrientationChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        ExportChipGroup<ExportMargin>(
          title: 'Margin',
          options: ExportMargin.values,
          selected: options.margin,
          labelBuilder: (m) => m.label,
          onSelected: onMarginChanged,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Icon(
              Symbols.workspace_premium_rounded,
              size: 18,
              color: context.docColors.gold,
            ),
            Expanded(
              child: AppSwitch(
                value: options.passwordEnabled,
                title: 'Password protect',
                subtitle:
                    options.passwordEnabled &&
                        (options.password?.isEmpty ?? true)
                    ? 'Set a password to continue'
                    : (options.passwordEnabled ? 'Password configured' : null),
                onChanged: onPasswordToggle,
              ),
            ),
          ],
        ),
        AppSwitch(
          value: options.searchablePdf,
          title: 'Searchable PDF (OCR)',
          subtitle: 'Adds a text layer so the PDF can be searched',
          onChanged: onSearchableToggle,
        ),
      ],
    );
  }
}
