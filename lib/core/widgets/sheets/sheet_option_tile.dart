import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Rounded grey option row used in sheets and dialogs. A selected row is
/// filled with the accent and checked; a destructive row uses the red tint.
class SheetOptionTile extends StatelessWidget {
  const SheetOptionTile({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.trailing,
    this.iconColor,
    this.isSelected = false,
    this.isDestructive = false,
    this.showChevron = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? subtitle;
  final Widget? trailing;
  final Color? iconColor;
  final bool isSelected;
  final bool isDestructive;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color fg = isSelected
        ? docColors.onAccent
        : isDestructive
        ? docColors.destructiveText
        : Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        button: true,
        selected: isSelected ? true : null,
        child: Material(
          color: isSelected
              ? docColors.accentButton
              : isDestructive
              ? docColors.destructiveTint
              : docColors.controlFill,
          borderRadius: AppRadii.roundedInput,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(
                        icon,
                        size: 22,
                        color: isSelected || isDestructive
                            ? fg
                            : iconColor ?? fg,
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            label,
                            style: AppTypography.rowTitle.copyWith(color: fg),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: AppTypography.bodySm.copyWith(
                                color: isSelected
                                    ? fg.withValues(alpha: 0.8)
                                    : context.mutedText,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    if (trailing != null)
                      trailing!
                    else if (isSelected)
                      Icon(Symbols.check_rounded, size: 20, color: fg)
                    else if (showChevron && !isDestructive)
                      Icon(
                        Symbols.chevron_right_rounded,
                        size: 20,
                        color: context.mutedText,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
