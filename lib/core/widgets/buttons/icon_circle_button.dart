import 'package:flutter/material.dart';

/// Gives round icon buttons inside a top bar their white background.
class BarButtonScope extends InheritedWidget {
  const BarButtonScope({super.key, required this.color, required super.child});

  final Color color;

  static Color? maybeColorOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BarButtonScope>()?.color;

  @override
  bool updateShouldNotify(BarButtonScope oldWidget) => color != oldWidget.color;
}

/// Circular icon button with guaranteed 48x48 touch target and subtle hover/active states.
class IconCircleButton extends StatelessWidget {
  const IconCircleButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.size = 44.0,
    this.tooltip,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Color base = iconColor ?? Theme.of(context).colorScheme.onSurface;
    final Color fg = onPressed == null
        ? base.withValues(alpha: base.a * 0.38)
        : base;

    final Widget button = Material(
      color:
          backgroundColor ??
          BarButtonScope.maybeColorOf(context) ??
          Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          child: IconTheme(
            data: IconThemeData(color: fg, size: 22),
            child: icon,
          ),
        ),
      ),
    );

    final Widget paddedButton = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Center(widthFactor: 1.0, heightFactor: 1.0, child: button),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: paddedButton);
    }
    return paddedButton;
  }
}
