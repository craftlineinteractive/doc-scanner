import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../dialogs/own_color_dialog.dart';

/// One row that scrolls sideways and opens with [selected] in view.
class _PickerRow extends StatefulWidget {
  const _PickerRow({required this.selected, required this.children});

  final int selected;
  final List<Widget> children;

  @override
  State<_PickerRow> createState() => _PickerRowState();
}

class _PickerRowState extends State<_PickerRow> {
  final GlobalKey _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  @override
  void didUpdateWidget(_PickerRow old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _show(const Duration(milliseconds: 200)),
      );
    }
  }

  void _show([Duration duration = Duration.zero]) {
    final BuildContext? at = _chosen.currentContext;
    if (!mounted || at == null) return;
    // Only this row moves, not the sheet around it.
    Scrollable.of(at).position.ensureVisible(
      at.findRenderObject()!,
      alignment: 0.5,
      duration: duration,
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: <Widget>[
        for (final (int i, Widget child) in widget.children.indexed)
          Padding(
            key: i == widget.selected ? _chosen : null,
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: child,
          ),
      ],
    ),
  );
}

/// Color swatches in one row; the last one opens a palette for an own color.
class FolderColorPicker extends StatelessWidget {
  const FolderColorPicker({
    super.key,
    required this.selectedKey,
    required this.onSelected,
  });

  final String selectedKey;
  final ValueChanged<String> onSelected;

  Future<void> _mix(BuildContext context) async {
    final (Color start, _) = FolderStyleTokens.resolveColors(
      selectedKey,
      context.docColors,
    );
    final Color? color = await OwnColorDialog.show(
      context,
      initial: FolderStyleTokens.ownColorOf(selectedKey) ?? start,
    );
    if (color != null) onSelected(FolderStyleTokens.keyForOwnColor(color));
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    const List<String> keys = FolderStyleTokens.colorKeys;
    final bool isOwn = FolderStyleTokens.ownColorOf(selectedKey) != null;

    return _PickerRow(
      selected: isOwn ? keys.length : keys.indexOf(selectedKey),
      children: <Widget>[
        for (final String key in keys)
          _Swatch(
            label: 'Folder color ${FolderStyleTokens.colorLabel(key)}',
            color: FolderStyleTokens.resolveColors(key, docColors).$1,
            isSelected: key == selectedKey,
            onTap: () => onSelected(key),
          ),
        _Swatch(
          label: isOwn
              ? '${FolderStyleTokens.colorLabel(selectedKey)}, change'
              : 'Choose your own color',
          color: isOwn
              ? FolderStyleTokens.resolveColors(selectedKey, docColors).$1
              : null,
          icon: Symbols.palette_rounded,
          isSelected: isOwn,
          onTap: () => _mix(context),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
    this.icon = Symbols.check_rounded,
  });

  final String label;

  /// Null for the one the user has not mixed yet.
  final Color? color;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    selected: isSelected,
    button: true,
    child: SizedBox.square(
      dimension: 48,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedPill,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color ?? context.docColors.surfaceSubdued,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 2.5,
                    )
                  : null,
            ),
            child: isSelected || color == null
                ? Icon(
                    icon,
                    size: 18,
                    color: color == null
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).cardTheme.color,
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}

/// Folder icons in one row, the chosen one in the folder color.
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
    final (Color accent, _) = FolderStyleTokens.resolveColors(
      selectedColorKey,
      docColors,
    );

    return _PickerRow(
      selected: FolderStyleTokens.icons.indexWhere(
        (FolderIconOption o) => o.icon == selectedIcon,
      ),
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
                    color: isSelected ? accent : docColors.surfaceSubdued,
                    borderRadius: AppRadii.roundedTile,
                  ),
                  child: Icon(
                    option.icon,
                    size: 20,
                    color: isSelected
                        ? Theme.of(context).cardTheme.color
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
