import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// 5-action bottom bar displayed during document selection mode on Home and Folder Detail.
class SelectionActionBar extends StatelessWidget {
  const SelectionActionBar({
    super.key,
    required this.selectedCount,
    required this.onShare,
    required this.onMerge,
    required this.onMove,
    required this.onDelete,
    required this.onMore,
  });

  final int selectedCount;
  final VoidCallback onShare;
  final VoidCallback onMerge;
  final VoidCallback onMove;
  final VoidCallback onDelete;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool hasAny = selectedCount > 0;
    final bool canMerge = selectedCount >= 2;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: AppRadii.roundedCardLarge,
          boxShadow: AppShadows.floating,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            height: 64,
            child: Row(
              children: <Widget>[
                _BarAction(
                  icon: Symbols.share_rounded,
                  label: 'Share',
                  enabled: hasAny,
                  onTap: onShare,
                ),
                _BarAction(
                  icon: Symbols.merge_rounded,
                  label: 'Merge',
                  enabled: canMerge,
                  onTap: onMerge,
                ),
                _BarAction(
                  icon: Symbols.drive_file_move_rounded,
                  label: 'Move',
                  enabled: hasAny,
                  onTap: onMove,
                ),
                _BarAction(
                  icon: Symbols.delete_rounded,
                  label: 'Delete',
                  enabled: hasAny,
                  activeColor: docColors.destructiveText,
                  onTap: onDelete,
                ),
                _BarAction(
                  icon: Symbols.more_vert_rounded,
                  label: 'More',
                  enabled: hasAny,
                  onTap: onMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.activeColor,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final Color enabledColor =
        activeColor ?? Theme.of(context).colorScheme.onSurface;
    final Color color = enabled
        ? enabledColor
        : context.mutedText.withValues(alpha: 0.45);

    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppTypography.labelSm.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
