import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../domain/saved_signature.dart';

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
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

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
                                : docColors.hairline,
                            width: selectedColorKey == ink.key ? 2.5 : 1,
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
                  label: Text(
                    preset.label,
                    style: AppTypography.labelSm.copyWith(
                      color: selectedThickness == preset ? primary : onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selected: selectedThickness == preset,
                  showCheckmark: false,
                  selectedColor: docColors.primaryTint,
                  backgroundColor: docColors.surfaceSubdued,
                  side: BorderSide(
                    color: selectedThickness == preset
                        ? primary
                        : docColors.hairline,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.roundedPill,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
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
