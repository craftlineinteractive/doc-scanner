import 'package:flutter/material.dart';
import '../../constants/app_durations.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Segmented choice pill for format switching (e.g. PDF | JPG) or view modes.
class SegmentedPill<T> extends StatelessWidget {
  const SegmentedPill({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onSelected,
    this.itemLabels,
    this.expandItems = false,
  });

  final List<T> items;
  final T selectedItem;
  final ValueChanged<T> onSelected;
  final Map<T, String>? itemLabels;
  final bool expandItems;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color track = isDark
        ? docColors.surfaceSubdued
        : Color.alphaBlend(
            Colors.black.withValues(alpha: 0.04),
            docColors.surfaceSubdued,
          );
    final Color thumb = isDark
        ? docColors.switchOff
        : Theme.of(context).cardTheme.color ?? Colors.white;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: track,
        borderRadius: AppRadii.roundedPill,
      ),
      padding: const EdgeInsets.all(4.0),
      child: Row(
        mainAxisSize: expandItems ? MainAxisSize.max : MainAxisSize.min,
        children: items.map((T item) {
          final bool isSelected = item == selectedItem;
          final String label = itemLabels?[item] ?? item.toString();

          final Widget chip = GestureDetector(
            onTap: () => onSelected(item),
            child: AnimatedContainer(
              duration: AppDurations.fast,
              curve: Curves.easeInOut,
              padding: EdgeInsets.symmetric(horizontal: expandItems ? 6 : 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? thumb : Colors.transparent,
                borderRadius: AppRadii.roundedPill,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMd.copyWith(
                    color: isSelected
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );

          return expandItems ? Expanded(child: chip) : chip;
        }).toList(),
      ),
    );
  }
}
