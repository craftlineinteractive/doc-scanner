import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../../theme/folder_style_tokens.dart';

enum TagChipSize { small, regular }

/// Pill chip showing a category colour dot, tag name, optional count, and close button.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.name,
    required this.colorKey,
    this.size = TagChipSize.regular,
    this.selected = false,
    this.count,
    this.onTap,
    this.onClose,
  });

  final String name;
  final String colorKey;
  final TagChipSize size;
  final bool selected;
  final int? count;
  final VoidCallback? onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final (Color dotColor, Color tintColor) = FolderStyleTokens.resolveColors(
      colorKey,
      docColors,
    );
    final bool isSmall = size == TagChipSize.small;
    final Color bg = selected
        ? docColors.accentButton
        : (isSmall ? tintColor : docColors.controlFill);

    final Widget chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppSpacing.sm : 14,
        vertical: isSmall ? 3 : 10,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadii.roundedPill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: isSmall ? 7 : 9,
            height: isSmall ? 7 : 9,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          SizedBox(width: isSmall ? 5 : 6),
          Flexible(
            child: Text(
              count != null ? '$name ($count)' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (isSmall ? AppTypography.labelSm : AppTypography.labelMd)
                  .copyWith(
                    color: selected
                        ? docColors.onAccent
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: isSmall ? FontWeight.w600 : FontWeight.w500,
                  ),
            ),
          ),
          if (onClose != null) ...<Widget>[
            const SizedBox(width: 4),
            Semantics(
              button: true,
              label: 'Clear $name',
              child: InkResponse(
                onTap: onClose,
                radius: 16,
                child: Icon(
                  Symbols.close_rounded,
                  size: 16,
                  color: selected
                      ? docColors.onAccent
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return chip;

    return Semantics(
      button: true,
      selected: selected,
      label: count != null ? '$name, $count' : name,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedPill,
        child: chip,
      ),
    );
  }
}
