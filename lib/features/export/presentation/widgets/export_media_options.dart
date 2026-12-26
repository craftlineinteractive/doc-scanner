import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../domain/export_format.dart';
import '../../domain/export_options.dart';
import 'export_choice_chips.dart';

/// JPG and PNG specific options rendered inside [ExportSheet].
class ImageExportOptionsSection extends StatelessWidget {
  const ImageExportOptionsSection({
    super.key,
    required this.options,
    required this.pageCount,
    required this.onResolutionChanged,
    required this.onImageQualityChanged,
    required this.onMergeLongImageToggle,
  });

  final ExportOptions options;
  final int pageCount;
  final ValueChanged<ExportResolution> onResolutionChanged;
  final ValueChanged<int> onImageQualityChanged;
  final ValueChanged<bool> onMergeLongImageToggle;

  @override
  Widget build(BuildContext context) {
    final bool isJpg = options.format == ExportFormat.jpg;
    final String imageCountLabel = options.mergePagesIntoLongImage
        ? '1 image will be created'
        : '$pageCount ${pageCount == 1 ? 'image' : 'images'} will be created';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExportChipGroup<ExportResolution>(
          title: 'Resolution',
          options: ExportResolution.values,
          selected: options.imageResolution,
          labelBuilder: (r) => r.label,
          onSelected: onResolutionChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        if (isJpg) ...<Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Quality',
                style: AppTypography.labelMd.copyWith(color: context.mutedText),
              ),
              Text(
                '${options.imageQuality}%',
                style: AppTypography.labelMd.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Slider(
            value: options.imageQuality.toDouble(),
            min: 10,
            max: 100,
            divisions: 18,
            label: '${options.imageQuality}%',
            onChanged: (double v) => onImageQualityChanged(v.round()),
          ),
        ] else ...<Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Compression',
                  style: AppTypography.labelMd.copyWith(
                    color: context.mutedText,
                  ),
                ),
              ),
              const StatusChip(
                label: 'Lossless',
                variant: StatusChipVariant.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppSwitch(
          value: options.mergePagesIntoLongImage,
          title: 'Merge all pages into one long image',
          onChanged: onMergeLongImageToggle,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            imageCountLabel,
            style: AppTypography.bodySm.copyWith(color: context.mutedText),
          ),
        ),
      ],
    );
  }
}

/// TXT and Word format-specific option blocks.
class TextAndWordOptionsSection extends StatelessWidget {
  const TextAndWordOptionsSection({
    super.key,
    required this.options,
    required this.isPremium,
    required this.onSeparatorsToggle,
    required this.onUpgradeTap,
  });

  final ExportOptions options;
  final bool isPremium;
  final ValueChanged<bool> onSeparatorsToggle;
  final VoidCallback onUpgradeTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    if (options.format == ExportFormat.txt) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const InfoBanner(
            title: 'OCR Text Export',
            subtitle: 'Text is extracted from the scanned pages using OCR.',
            subtitleMaxLines: 2,
            icon: Icon(Symbols.text_fields_rounded),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSwitch(
            value: options.includePageSeparators,
            title: 'Include page separators',
            onChanged: onSeparatorsToggle,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const InfoBanner(
          title: 'Word Document Conversion',
          subtitle:
              'Pages are converted to an editable document using OCR. Layout may differ.',
          subtitleMaxLines: 3,
          icon: Icon(Symbols.description_rounded),
        ),
        if (!isPremium) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: docColors.goldTint,
            borderRadius: AppRadii.roundedInput,
            child: InkWell(
              onTap: onUpgradeTap,
              borderRadius: AppRadii.roundedInput,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.workspace_premium_rounded,
                      size: 18,
                      color: docColors.gold,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Pro feature — Doc Scanner Pro required to export Word.',
                        style: AppTypography.bodySm.copyWith(
                          color: context.docColors.goldText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
