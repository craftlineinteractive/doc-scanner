import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../scan_review/domain/crop_shape.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/chips/app_choice_chip.dart';

/// 3rd-tier elevated crop toolbar with aspect ratios, auto detect, flip, and apply.
class PostScanCropToolbar extends StatelessWidget {
  const PostScanCropToolbar({
    super.key,
    required this.selectedShape,
    required this.onShapeSelected,
    required this.onAutoDetect,
    required this.onFlip,
    required this.onCancel,
    required this.onApply,
  });

  final CropShape selectedShape;
  final ValueChanged<CropShape> onShapeSelected;
  final VoidCallback onAutoDetect;
  final VoidCallback onFlip;
  final VoidCallback onCancel;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: Row(
        children: <Widget>[
          Expanded(
            child: SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  _chip(
                    label: 'Free',
                    selected: selectedShape == CropShape.free,
                    onTap: () => onShapeSelected(CropShape.free),
                  ),
                  _chip(
                    label: 'Original',
                    selected: selectedShape == CropShape.original,
                    onTap: () => onShapeSelected(CropShape.original),
                  ),
                  _chip(
                    label: 'A4',
                    selected: selectedShape == CropShape.a4,
                    onTap: () => onShapeSelected(CropShape.a4),
                  ),
                  _chip(
                    icon: Symbols.auto_fix_high_rounded,
                    label: 'Auto',
                    onTap: onAutoDetect,
                  ),
                  _chip(
                    icon: Symbols.flip_rounded,
                    label: 'Flip',
                    onTap: onFlip,
                  ),
                ],
              ),
            ),
          ),
          IconCircleButton(
            icon: const Icon(Symbols.close_rounded),
            backgroundColor: context.docColors.surfaceSubdued,
            size: 40,
            tooltip: 'Close',
            onPressed: onCancel,
          ),
          IconCircleButton(
            icon: const Icon(Symbols.check_rounded),
            iconColor: context.docColors.onAccent,
            backgroundColor: context.docColors.accentButton,
            size: 40,
            tooltip: 'Apply crop',
            onPressed: onApply,
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required VoidCallback onTap,
    IconData? icon,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Center(
        child: AppChoiceChip(
          label: label,
          icon: icon,
          selected: selected,
          onTap: onTap,
        ),
      ),
    );
  }
}
