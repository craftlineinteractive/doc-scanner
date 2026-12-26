import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';

/// Content card rendering recognized text with interactive edit/done toggle.
class OcrContentCard extends StatefulWidget {
  const OcrContentCard({
    super.key,
    required this.text,
    required this.isEditing,
    required this.onToggleEdit,
    required this.onSaveText,
  });

  final String text;
  final bool isEditing;
  final VoidCallback onToggleEdit;
  final ValueChanged<String> onSaveText;

  @override
  State<OcrContentCard> createState() => _OcrContentCardState();
}

class _OcrContentCardState extends State<OcrContentCard> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.text);
  }

  @override
  void didUpdateWidget(covariant OcrContentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text && widget.text != _controller.text) {
      _controller.text = widget.text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> paragraphs = widget.text.split('\n\n');
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Header row with Edit / Done action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Recognized text content',
                  style: AppTypography.labelSm.copyWith(color: muted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  if (widget.isEditing) {
                    widget.onSaveText(_controller.text);
                  }
                  widget.onToggleEdit();
                },
                borderRadius: AppRadii.roundedMd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        widget.isEditing
                            ? Symbols.check_rounded
                            : Symbols.edit_rounded,
                        size: 15,
                        color: context.docColors.link,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.isEditing ? 'Done' : 'Edit',
                        style: AppTypography.labelSm.copyWith(
                          color: context.docColors.link,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Body text (Read view or Multiline editable TextField)
          Expanded(
            child: widget.isEditing
                ? TextField(
                    controller: _controller,
                    autofocus: true,
                    maxLines: null,
                    expands: true,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      filled: false,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    style: AppTypography.bodySm.copyWith(
                      height: 1.6,
                      color: onSurface,
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (paragraphs.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              paragraphs.first,
                              style: AppTypography.headlineSm.copyWith(
                                color: onSurface,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ...paragraphs
                            .skip(1)
                            .map(
                              (String p) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  p,
                                  style: AppTypography.bodySm.copyWith(
                                    height: 1.6,
                                    color: onSurface,
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
