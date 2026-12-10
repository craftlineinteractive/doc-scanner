import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';

/// Selectable pill/card chip used for Export format, page size, quality, and orientation.
class ExportSelectableChip extends StatelessWidget {
  const ExportSelectableChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.showCrown = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showCrown;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color selectedFg = isDark
        ? AppColors.cameraAccentLight
        : AppColors.primary;

    return Semantics(
      selected: isSelected,
      button: true,
      label: label,
      child: Material(
        color: isSelected
            ? docColors.primaryTint
            : (Theme.of(context).cardTheme.color ??
                  Theme.of(context).colorScheme.surface),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.roundedInput,
          side: BorderSide(
            color: isSelected ? AppColors.primary : docColors.hairline,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    style: AppTypography.labelMd.copyWith(
                      color: isSelected
                          ? selectedFg
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                  if (showCrown) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Symbols.workspace_premium_rounded,
                      size: 16,
                      color: docColors.gold,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Labeled section wrapping multiple [ExportSelectableChip] choices cleanly.
class ExportChipGroup<T> extends StatelessWidget {
  const ExportChipGroup({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
    this.crownPredicate,
  });

  final String title;
  final List<T> options;
  final T selected;
  final String Function(T option) labelBuilder;
  final ValueChanged<T> onSelected;
  final bool Function(T option)? crownPredicate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: AppTypography.labelMd.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: options.map((T option) {
            return ExportSelectableChip(
              label: labelBuilder(option),
              isSelected: option == selected,
              showCrown: crownPredicate?.call(option) ?? false,
              onTap: () => onSelected(option),
            );
          }).toList(),
        ),
      ],
    );
  }
}
