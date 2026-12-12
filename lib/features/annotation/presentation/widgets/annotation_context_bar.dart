import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../application/annotation_editor_provider.dart';
import '../../domain/annotation.dart';
import '../../domain/annotation_palette.dart';

/// Context-sensitive bar above the primary tool row (palette, thickness, shapes, hints).
class AnnotationContextBar extends StatelessWidget {
  const AnnotationContextBar({
    super.key,
    required this.state,
    required this.onColorSelected,
    required this.onWidthChanged,
    required this.onShapeSelected,
    required this.onDeleteSelected,
  });

  final AnnotationEditorState state;
  final ValueChanged<String> onColorSelected;
  final ValueChanged<double> onWidthChanged;
  final ValueChanged<ShapeKind> onShapeSelected;
  final VoidCallback onDeleteSelected;

  (double min, double max, int displayMax) _rangeFor(AnnotationTool tool) {
    return switch (tool) {
      AnnotationTool.pen => (0.0025, 0.030, 12),
      AnnotationTool.highlighter => (0.020, 0.070, 28),
      AnnotationTool.shapes => (0.0025, 0.030, 12),
      AnnotationTool.whiteout => (0.020, 0.100, 40),
      AnnotationTool.eraser => (0.020, 0.100, 40),
      _ => (0.0025, 0.030, 12),
    };
  }

  @override
  Widget build(BuildContext context) {
    final AnnotationTool tool = state.activeTool;
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (tool == AnnotationTool.text) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          'Tap the page to add text',
          style: AppTypography.bodySm.copyWith(color: muted),
        ),
      );
    }

    if (tool == AnnotationTool.select) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                state.selectedAnnotation != null
                    ? 'Drag to move · corner to resize'
                    : 'Tap an item to select · double-tap text to edit',
                style: AppTypography.bodySm.copyWith(color: muted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (state.selectedAnnotation != null)
              TextActionButton(
                label: 'Delete',
                isDestructive: true,
                onPressed: onDeleteSelected,
              ),
          ],
        ),
      );
    }

    final bool showPalette =
        tool == AnnotationTool.pen ||
        tool == AnnotationTool.highlighter ||
        tool == AnnotationTool.shapes;
    final (double minW, double maxW, int maxPt) = _rangeFor(tool);
    final double clampedW = state.currentWidthNorm.clamp(minW, maxW);
    final int displaySize =
        (1 + ((clampedW - minW) / (maxW - minW)) * (maxPt - 1)).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (tool == AnnotationTool.shapes)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  for (final ShapeKind kind in ShapeKind.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Semantics(
                        button: true,
                        selected: state.shapeKind == kind,
                        label: '${_shapeLabel(kind)} shape',
                        child: ChoiceChip(
                          label: Text(
                            _shapeLabel(kind),
                            style: AppTypography.labelSm.copyWith(
                              color: state.shapeKind == kind
                                  ? primary
                                  : Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: state.shapeKind == kind,
                          showCheckmark: false,
                          selectedColor: docColors.primaryTint,
                          backgroundColor: docColors.surfaceSubdued,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.roundedPill,
                          ),
                          onSelected: (_) => onShapeSelected(kind),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (showPalette)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final AnnotationInk ink in AnnotationPalette.standard)
                    Semantics(
                      button: true,
                      selected: state.currentColorKey == ink.key,
                      label: '${ink.label} colour',
                      child: InkResponse(
                        onTap: () => onColorSelected(ink.key),
                        radius: 22,
                        child: SizedBox(
                          width: 48,
                          height: 44,
                          child: Center(
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: ink.color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: state.currentColorKey == ink.key
                                      ? primary
                                      : docColors.hairline,
                                  width: state.currentColorKey == ink.key
                                      ? 2.5
                                      : 1,
                                ),
                              ),
                              child: state.currentColorKey == ink.key
                                  ? const Icon(
                                      Symbols.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Row(
            children: <Widget>[
              const SizedBox(width: AppSpacing.xs),
              Container(
                width: (6 + ((clampedW - minW) / (maxW - minW)) * 16).clamp(
                  6.0,
                  22.0,
                ),
                height: (6 + ((clampedW - minW) / (maxW - minW)) * 16).clamp(
                  6.0,
                  22.0,
                ),
                decoration: BoxDecoration(
                  color: tool == AnnotationTool.eraser
                      ? docColors.hairline
                      : AnnotationPalette.colorForKey(state.currentColorKey),
                  shape: BoxShape.circle,
                  border: Border.all(color: docColors.hairline),
                ),
              ),
              Expanded(
                child: Semantics(
                  label:
                      '${tool == AnnotationTool.eraser ? "Eraser" : "Stroke"} size, $displaySize',
                  child: Slider(
                    value: clampedW,
                    min: minW,
                    max: maxW,
                    onChanged: onWidthChanged,
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                child: Text(
                  '$displaySize',
                  style: AppTypography.labelSm.copyWith(color: muted),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _shapeLabel(ShapeKind kind) {
    return switch (kind) {
      ShapeKind.rectangle => 'Rectangle',
      ShapeKind.ellipse => 'Ellipse',
      ShapeKind.line => 'Line',
      ShapeKind.arrow => 'Arrow',
    };
  }
}
