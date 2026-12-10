import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';

/// Row of 8 circular color swatches for customizing folder accent and tint.
class FolderColorPicker extends StatelessWidget {
  const FolderColorPicker({
    super.key,
    required this.selectedKey,
    required this.onSelected,
  });

  final String selectedKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: FolderStyleTokens.colorKeys.map((String key) {
        final (Color accent, _) = FolderStyleTokens.resolveColors(
          key,
          docColors,
        );
        final bool isSelected = key == selectedKey;
        return Semantics(
          label: 'Folder color ${FolderStyleTokens.colorLabel(key)}',
          selected: isSelected,
          button: true,
          child: SizedBox(
            width: 48,
            height: 48,
            child: InkWell(
              onTap: () => onSelected(key),
              borderRadius: AppRadii.roundedPill,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 2.5,
                          )
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(
                          Symbols.check_rounded,
                          size: 18,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Grid of 8 rounded-square icon options paired with the chosen folder color.
class FolderIconPicker extends StatelessWidget {
  const FolderIconPicker({
    super.key,
    required this.selectedIcon,
    required this.selectedColorKey,
    required this.onSelected,
  });

  final IconData selectedIcon;
  final String selectedColorKey;
  final ValueChanged<IconData> onSelected;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final (Color accent, Color tint) = FolderStyleTokens.resolveColors(
      selectedColorKey,
      docColors,
    );

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: FolderStyleTokens.icons.map((FolderIconOption option) {
        final bool isSelected = option.icon == selectedIcon;
        return Semantics(
          label: 'Folder icon ${option.label}',
          selected: isSelected,
          button: true,
          child: SizedBox(
            width: 48,
            height: 48,
            child: InkWell(
              onTap: () => onSelected(option.icon),
              borderRadius: AppRadii.roundedMd,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected ? tint : docColors.surfaceSubdued,
                    borderRadius: AppRadii.roundedMd,
                    border: Border.all(
                      color: isSelected ? accent : docColors.hairline,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: Icon(
                    option.icon,
                    size: 20,
                    color: isSelected
                        ? accent
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
