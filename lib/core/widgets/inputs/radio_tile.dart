import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Single selectable option row: the selected row is filled and checked.
class RadioTile<T> extends StatelessWidget {
  const RadioTile({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  bool get _isSelected => value == groupValue;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color fg = _isSelected
        ? docColors.onAccent
        : Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: _isSelected,
        child: Material(
          color: _isSelected ? docColors.accentButton : docColors.controlFill,
          borderRadius: AppRadii.roundedInput,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onChanged != null ? () => onChanged!(value) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title,
                            style: AppTypography.rowTitle.copyWith(color: fg),
                          ),
                          if (subtitle != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: AppTypography.bodySm.copyWith(
                                color: _isSelected
                                    ? fg.withValues(alpha: 0.8)
                                    : Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      trailing!,
                    ],
                    if (_isSelected) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(Symbols.check_rounded, size: 20, color: fg),
                    ],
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
