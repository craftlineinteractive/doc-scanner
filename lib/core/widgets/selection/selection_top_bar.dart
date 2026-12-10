import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../buttons/icon_circle_button.dart';

/// Top bar shown in document multi-selection mode on Home and Folder Detail.
class SelectionTopBar extends StatelessWidget implements PreferredSizeWidget {
  const SelectionTopBar({
    super.key,
    required this.selectedCount,
    required this.onClose,
    required this.onSelectAll,
    this.allSelected = false,
  });

  final int selectedCount;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final bool allSelected;

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context) {
    final Color fg = Theme.of(context).colorScheme.onSurface;
    final Color bg =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Container(
      color: bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: <Widget>[
              IconCircleButton(
                icon: const Icon(Symbols.close_rounded),
                iconColor: fg,
                onPressed: onClose,
                tooltip: 'Exit selection',
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$selectedCount selected',
                    style: AppTypography.headlineMd.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              IconCircleButton(
                icon: Icon(
                  allSelected
                      ? Symbols.deselect_rounded
                      : Symbols.select_all_rounded,
                ),
                iconColor: AppColors.primary,
                onPressed: onSelectAll,
                tooltip: allSelected ? 'Deselect all' : 'Select all',
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }
}
