import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../domain/saved_signature.dart';
import '../../../../core/theme/doc_colors.dart';

/// Ink colour & thickness selector row for [SignaturePadSheet].
class SignaturePadControls extends StatelessWidget {
  const SignaturePadControls({
    super.key,
    required this.selectedColorKey,
    required this.selectedThickness,
    required this.canUndo,
    required this.onColorChanged,
    required this.onThicknessChanged,
    required this.onUndo,
    required this.onClear,
  });

  final String selectedColorKey;
  final SignatureThickness selectedThickness;
  final bool canUndo;
  final ValueChanged<String> onColorChanged;
  final ValueChanged<SignatureThickness> onThicknessChanged;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final AnnotationInk ink in AnnotationPalette.signatureInks)
              Semantics(
                button: true,
                selected: selectedColorKey == ink.key,
                label: '${ink.label} ink',
                child: InkResponse(
                  onTap: () => onColorChanged(ink.key),
                  radius: 22,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: ink.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selectedColorKey == ink.key
                                ? primary
                                : context.mutedText.withValues(alpha: 0.35),
                            width: 2.5,
                          ),
                        ),
                        child: selectedColorKey == ink.key
                            ? const Icon(
                                Symbols.check_rounded,
                                size: 15,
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
        Wrap(
          spacing: 6,
          children: <Widget>[
            for (final SignatureThickness preset in SignatureThickness.values)
              Semantics(
                button: true,
                selected: selectedThickness == preset,
                label: '${preset.label} stroke',
                child: ChoiceChip(
                  label: Text(preset.label),
                  selected: selectedThickness == preset,
                  onSelected: (_) => onThicknessChanged(preset),
                ),
              ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextActionButton(label: 'Undo', onPressed: canUndo ? onUndo : null),
            TextActionButton(
              label: 'Clear',
              onPressed: canUndo ? onClear : null,
            ),
          ],
        ),
      ],
    );
  }
}
