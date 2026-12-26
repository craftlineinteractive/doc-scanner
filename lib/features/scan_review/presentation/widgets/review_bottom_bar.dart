import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../application/review_ui_provider.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

/// Main bottom action bar for Scan Review offering 6 editing tools and document finalize action.
class ReviewBottomBar extends StatelessWidget {
  const ReviewBottomBar({
    super.key,
    required this.activeMode,
    required this.onTapCrop,
    required this.onTapColor,
    required this.onTapRotate,
    required this.onTapArrange,
    required this.onTapRetake,
    required this.onTapDelete,
    required this.onTapSave,
  });

  final ReviewToolbarMode activeMode;
  final VoidCallback onTapCrop;
  final VoidCallback onTapColor;
  final VoidCallback onTapRotate;
  final VoidCallback onTapArrange;
  final VoidCallback onTapRetake;
  final VoidCallback onTapDelete;
  final VoidCallback onTapSave;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: Row(
        children: <Widget>[
          // 6 Evenly Spaced Tools
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                Expanded(
                  child: DockTool(
                    icon: Icons.crop_rounded,
                    label: 'Crop',
                    isActive: activeMode == ReviewToolbarMode.crop,
                    minWidth: 0,
                    onTap: onTapCrop,
                  ),
                ),
                Expanded(
                  child: DockTool(
                    icon: Icons.palette_outlined,
                    label: 'Color',
                    isActive: activeMode == ReviewToolbarMode.color,
                    minWidth: 0,
                    onTap: onTapColor,
                  ),
                ),
                Expanded(
                  child: DockTool(
                    icon: Icons.rotate_right_rounded,
                    label: 'Rotate',
                    minWidth: 0,
                    onTap: onTapRotate,
                  ),
                ),
                Expanded(
                  child: DockTool(
                    icon: Icons.grid_view_rounded,
                    label: 'Arrange',
                    minWidth: 0,
                    onTap: onTapArrange,
                  ),
                ),
                Expanded(
                  child: DockTool(
                    icon: Icons.camera_alt_outlined,
                    label: 'Retake',
                    minWidth: 0,
                    onTap: onTapRetake,
                  ),
                ),
                Expanded(
                  child: DockTool(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete',
                    isDestructive: true,
                    minWidth: 0,
                    onTap: onTapDelete,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 4),
          IconCircleButton(
            icon: const Icon(Symbols.check_rounded),
            iconColor: context.docColors.onAccent,
            backgroundColor: context.docColors.accentButton,
            size: 48,
            tooltip: 'Save',
            onPressed: onTapSave,
          ),
        ],
      ),
    );
  }
}
