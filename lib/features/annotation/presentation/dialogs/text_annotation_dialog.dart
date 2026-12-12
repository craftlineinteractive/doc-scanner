import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../domain/annotation.dart';
import '../../domain/annotation_palette.dart';

/// Font size presets for text annotations stored as fractions of page width.
enum TextSizePreset {
  small('Small', 0.032),
  medium('Medium', 0.044),
  large('Large', 0.060);

  const TextSizePreset(this.label, this.sizeNorm);
  final String label;
  final double sizeNorm;
}

/// Result returned when adding or editing a [TextAnnotation].
class TextAnnotationInput {
  const TextAnnotationInput({
    required this.text,
    required this.colorKey,
    required this.sizeNorm,
  });

  final String text;
  final String colorKey;
  final double sizeNorm;
}

/// Keyboard-safe dialog for composing or editing a multi-line text annotation.
class TextAnnotationDialog extends StatefulWidget {
  const TextAnnotationDialog({
    super.key,
    this.initialText = '',
    this.initialColorKey = AnnotationPalette.inkKey,
    this.initialSizeNorm = 0.044,
    this.isEditing = false,
  });

  final String initialText;
  final String initialColorKey;
  final double initialSizeNorm;
  final bool isEditing;

  static Future<TextAnnotationInput?> show(
    BuildContext context, {
    String initialText = '',
    String initialColorKey = AnnotationPalette.inkKey,
    double initialSizeNorm = 0.044,
    bool isEditing = false,
  }) {
    return showDialog<TextAnnotationInput>(
      context: context,
      builder: (_) => TextAnnotationDialog(
        initialText: initialText,
        initialColorKey: initialColorKey,
        initialSizeNorm: initialSizeNorm,
        isEditing: isEditing,
      ),
    );
  }

  @override
  State<TextAnnotationDialog> createState() => _TextAnnotationDialogState();
}

class _TextAnnotationDialogState extends State<TextAnnotationDialog> {
  late final TextEditingController _controller;
  late String _colorKey;
  late double _sizeNorm;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _colorKey = widget.initialColorKey;
    _sizeNorm = widget.initialSizeNorm;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final String trimmed = _controller.text.trim();
    final bool canSubmit =
        trimmed.isNotEmpty && trimmed.length <= TextAnnotation.maxLength;

    return AppDialog(
      title: widget.isEditing ? 'Edit text' : 'Add text',
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppTextField(
              controller: _controller,
              hintText: 'Enter annotation text',
              autofocus: true,
              maxLines: 4,
              maxLength: TextAnnotation.maxLength,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(TextAnnotation.maxLength),
              ],
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Size',
              style: AppTypography.labelMd.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: <Widget>[
                for (final TextSizePreset preset in TextSizePreset.values)
                  Semantics(
                    button: true,
                    selected: (_sizeNorm - preset.sizeNorm).abs() < 0.005,
                    label: '${preset.label} text size',
                    child: ChoiceChip(
                      label: Text(
                        preset.label,
                        style: AppTypography.labelSm.copyWith(
                          color: (_sizeNorm - preset.sizeNorm).abs() < 0.005
                              ? primary
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: (_sizeNorm - preset.sizeNorm).abs() < 0.005,
                      showCheckmark: false,
                      selectedColor: docColors.primaryTint,
                      backgroundColor: docColors.surfaceSubdued,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.roundedPill,
                      ),
                      onSelected: (_) =>
                          setState(() => _sizeNorm = preset.sizeNorm),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Colour',
              style: AppTypography.labelMd.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 4,
              children: <Widget>[
                for (final AnnotationInk ink in AnnotationPalette.standard)
                  Semantics(
                    button: true,
                    selected: _colorKey == ink.key,
                    label: '${ink.label} text colour',
                    child: InkResponse(
                      onTap: () => setState(() => _colorKey = ink.key),
                      radius: 22,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: ink.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _colorKey == ink.key
                                    ? primary
                                    : docColors.hairline,
                                width: _colorKey == ink.key ? 2.5 : 1,
                              ),
                            ),
                            child: _colorKey == ink.key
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
          ],
        ),
      ),
      actions: <Widget>[
        Expanded(
          child: SecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PrimaryButton(
            label: widget.isEditing ? 'Save' : 'Add',
            onPressed: canSubmit
                ? () => Navigator.of(context).pop(
                    TextAnnotationInput(
                      text: trimmed,
                      colorKey: _colorKey,
                      sizeNorm: _sizeNorm,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
