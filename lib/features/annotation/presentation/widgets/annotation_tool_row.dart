import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/buttons/tool_button.dart';
import '../../application/annotation_editor_provider.dart';

/// Horizontally scrollable row of the 7 annotation tools (min 48dp targets).
class AnnotationToolRow extends StatelessWidget {
  const AnnotationToolRow({
    super.key,
    required this.activeTool,
    required this.onToolSelected,
  });

  final AnnotationTool activeTool;
  final ValueChanged<AnnotationTool> onToolSelected;

  @override
  Widget build(BuildContext context) {
    const List<(AnnotationTool, IconData, String)> items =
        <(AnnotationTool, IconData, String)>[
          (
            AnnotationTool.select,
            Symbols.arrow_selector_tool_rounded,
            'Select',
          ),
          (AnnotationTool.pen, Symbols.edit_rounded, 'Pen'),
          (
            AnnotationTool.highlighter,
            Symbols.ink_highlighter_rounded,
            'Highlighter',
          ),
          (AnnotationTool.text, Symbols.title_rounded, 'Text'),
          (AnnotationTool.shapes, Symbols.shapes_rounded, 'Shapes'),
          (AnnotationTool.whiteout, Symbols.ink_eraser_rounded, 'Whiteout'),
          (AnnotationTool.eraser, Symbols.auto_fix_off_rounded, 'Eraser'),
        ];

    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        children: <Widget>[
          for (final (AnnotationTool tool, IconData icon, String label)
              in items)
            Semantics(
              button: true,
              selected: activeTool == tool,
              label: '$label tool',
              child: ToolButton(
                icon: Icon(icon),
                label: label,
                isSelected: activeTool == tool,
                onPressed: () => onToolSelected(tool),
              ),
            ),
        ],
      ),
    );
  }
}
