import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/theme/doc_colors.dart';

/// 2nd-tier editing sub-toolbar (Crop, Filter, Rotate, Erase, Sign, Watermark, Close).
class PostScanEditToolbar extends StatelessWidget {
  const PostScanEditToolbar({
    super.key,
    required this.onCropTap,
    required this.onFilterTap,
    required this.onRotateTap,
    required this.onEraseTap,
    required this.onSignTap,
    required this.onWatermarkTap,
    required this.onCloseTap,
    this.onAnnotateTap,
  });

  final VoidCallback onCropTap;
  final VoidCallback onFilterTap;
  final VoidCallback onRotateTap;
  final VoidCallback onEraseTap;
  final VoidCallback onSignTap;
  final VoidCallback onWatermarkTap;
  final VoidCallback onCloseTap;
  final VoidCallback? onAnnotateTap;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: Row(
        children: <Widget>[
          Expanded(
            child: ToolDockRow(
              children: <Widget>[
                DockTool(
                  icon: Symbols.crop_rounded,
                  label: 'Crop',
                  onTap: onCropTap,
                ),
                DockTool(
                  icon: Symbols.auto_fix_high_rounded,
                  label: 'Filter',
                  onTap: onFilterTap,
                ),
                DockTool(
                  icon: Symbols.rotate_right_rounded,
                  label: 'Rotate',
                  onTap: onRotateTap,
                ),
                DockTool(
                  icon: Symbols.ink_eraser_rounded,
                  label: 'Erase',
                  onTap: onEraseTap,
                ),
                if (onAnnotateTap != null)
                  DockTool(
                    icon: Symbols.edit_note_rounded,
                    label: 'Annotate',
                    onTap: onAnnotateTap!,
                  ),
                DockTool(
                  icon: Symbols.draw_rounded,
                  label: 'Sign',
                  onTap: onSignTap,
                ),
                DockTool(
                  icon: Symbols.branding_watermark_rounded,
                  label: 'Watermark',
                  onTap: onWatermarkTap,
                ),
              ],
            ),
          ),
          IconCircleButton(
            icon: const Icon(Symbols.close_rounded),
            backgroundColor: context.docColors.surfaceSubdued,
            size: 40,
            tooltip: 'Close',
            onPressed: onCloseTap,
          ),
        ],
      ),
    );
  }
}
