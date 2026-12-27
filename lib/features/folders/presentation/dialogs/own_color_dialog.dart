import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';

/// Palette for mixing a color: a field for strength and brightness, a bar for
/// the hue and the code of the color to type.
class OwnColorDialog extends StatefulWidget {
  const OwnColorDialog({super.key, required this.initial});

  final Color initial;

  static Future<Color?> show(BuildContext context, {required Color initial}) =>
      showDialog<Color>(
        context: context,
        builder: (_) => OwnColorDialog(initial: initial),
      );

  @override
  State<OwnColorDialog> createState() => _OwnColorDialogState();
}

class _OwnColorDialogState extends State<OwnColorDialog> {
  late HSVColor _color = HSVColor.fromColor(widget.initial);
  late final TextEditingController _code = TextEditingController(
    text: FolderStyleTokens.hexOf(widget.initial),
  );
  bool _isCodeWrong = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _pick(HSVColor color) => setState(() {
    _color = color;
    _isCodeWrong = false;
    _code.text = FolderStyleTokens.hexOf(color.toColor());
  });

  void _typed(String text) {
    final Color? color = FolderStyleTokens.colorFromHex(text);
    setState(() {
      _isCodeWrong = color == null;
      if (color != null) _color = HSVColor.fromColor(color);
    });
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color color = _color.toColor();
    final (Color accent, Color tint) = FolderStyleTokens.readablePair(
      color,
      isDark: Theme.of(context).brightness == Brightness.dark,
    );
    return AppDialog(
      title: 'Your own color',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Field(color: _color, onChanged: _pick),
          const SizedBox(height: AppSpacing.md),
          _HueBar(color: _color, onChanged: _pick),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: AppRadii.roundedTile,
                ),
                child: Icon(Symbols.folder_rounded, color: accent, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _code,
                  maxLength: 7,
                  autocorrect: false,
                  onChanged: _typed,
                  decoration: InputDecoration(
                    labelText: 'Color code',
                    counterText: '',
                    errorText: _isCodeWrong ? 'Six digits, 0–9 and A–F' : null,
                    errorMaxLines: 2,
                    errorStyle: TextStyle(color: docColors.destructive),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          color: context.mutedText,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextActionButton(
          label: 'Use color',
          onPressed: _isCodeWrong
              ? null
              : () => Navigator.of(context).pop(color),
        ),
      ],
    );
  }
}

/// Strength from left to right, brightness from bottom to top.
class _Field extends StatelessWidget {
  const _Field({required this.color, required this.onChanged});

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 160,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        void at(Offset p) => onChanged(
          color
              .withSaturation((p.dx / box.maxWidth).clamp(0.0, 1.0))
              .withValue(1 - (p.dy / box.maxHeight).clamp(0.0, 1.0)),
        );
        return Semantics(
          label: 'Strength and brightness',
          value:
              '${(color.saturation * 100).round()} percent strong, '
              '${(color.value * 100).round()} percent bright',
          child: GestureDetector(
            onPanDown: (DragDownDetails d) => at(d.localPosition),
            onPanUpdate: (DragUpdateDetails d) => at(d.localPosition),
            child: ClipRRect(
              borderRadius: AppRadii.roundedMd,
              child: CustomPaint(
                size: Size.infinite,
                painter: _FieldPainter(color),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _FieldPainter extends CustomPainter {
  const _FieldPainter(this.color);

  final HSVColor color;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect area = Offset.zero & size;
    canvas
      ..drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              Colors.white,
              HSVColor.fromAHSV(1, color.hue, 1, 1).toColor(),
            ],
          ).createShader(area),
      )
      ..drawRect(
        area,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0x00000000), Color(0xFF000000)],
          ).createShader(area),
      );
    _paintKnob(
      canvas,
      Offset(color.saturation * size.width, (1 - color.value) * size.height),
      color.toColor(),
    );
  }

  @override
  bool shouldRepaint(_FieldPainter old) => old.color != color;
}

class _HueBar extends StatelessWidget {
  const _HueBar({required this.color, required this.onChanged});

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;

  void _set(double hue) => onChanged(color.withHue(hue.clamp(0.0, 359.9)));

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        void at(Offset p) => _set(p.dx / box.maxWidth * 360);
        return Semantics(
          slider: true,
          label: 'Color',
          value: '${color.hue.round()} degrees',
          increasedValue: '${(color.hue + 15).clamp(0, 359).round()} degrees',
          decreasedValue: '${(color.hue - 15).clamp(0, 359).round()} degrees',
          onIncrease: () => _set(color.hue + 15),
          onDecrease: () => _set(color.hue - 15),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (DragDownDetails d) => at(d.localPosition),
            onPanUpdate: (DragUpdateDetails d) => at(d.localPosition),
            child: CustomPaint(
              size: Size.infinite,
              painter: _HuePainter(color.hue),
            ),
          ),
        );
      },
    ),
  );
}

class _HuePainter extends CustomPainter {
  const _HuePainter(this.hue);

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bar = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width,
      height: 20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, const Radius.circular(10)),
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[
            for (int h = 0; h <= 360; h += 60)
              HSVColor.fromAHSV(1, h % 360, 1, 1).toColor(),
          ],
        ).createShader(bar),
    );
    _paintKnob(
      canvas,
      Offset(
        (hue / 360 * size.width).clamp(12.0, size.width - 12),
        bar.center.dy,
      ),
      HSVColor.fromAHSV(1, hue, 1, 1).toColor(),
    );
  }

  @override
  bool shouldRepaint(_HuePainter old) => old.hue != hue;
}

void _paintKnob(Canvas canvas, Offset at, Color color) => canvas
  ..drawCircle(at, 13, Paint()..color = const Color(0x66000000))
  ..drawCircle(at, 12, Paint()..color = Colors.white)
  ..drawCircle(at, 9, Paint()..color = color);
