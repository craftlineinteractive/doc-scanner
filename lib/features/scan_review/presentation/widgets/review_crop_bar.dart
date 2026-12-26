import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

/// Secondary action toolbar displayed when Crop sub-mode is active in Scan Review.
class ReviewCropBar extends StatelessWidget {
  const ReviewCropBar({
    super.key,
    required this.onFreeCrop,
    required this.onAutoDetect,
    required this.onFlip,
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onFreeCrop;
  final VoidCallback onAutoDetect;
  final VoidCallback onFlip;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                DockTool(
                  icon: Icons.crop_rounded,
                  label: 'Free',
                  isActive: true,
                  onTap: onFreeCrop,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: DockTool(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Auto Detect',
                    isActive: false,
                    onTap: onAutoDetect,
                  ),
                ),
                const SizedBox(width: 8),
                DockTool(
                  icon: Icons.flip_rounded,
                  label: 'Flip',
                  isActive: false,
                  onTap: onFlip,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconCircleButton(
            icon: const Icon(Symbols.close_rounded),
            backgroundColor: context.docColors.surfaceSubdued,
            size: 40,
            tooltip: 'Cancel crop',
            onPressed: onCancel,
          ),
          IconCircleButton(
            icon: const Icon(Symbols.check_rounded),
            iconColor: context.docColors.onAccent,
            backgroundColor: context.docColors.accentButton,
            size: 40,
            tooltip: 'Apply crop',
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}
