import 'package:flutter/material.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../../theme/surface_theme.dart';

/// White rounded card that floats above the canvas and holds the bottom tools
/// of viewers and editors.
class ToolDock extends StatelessWidget {
  const ToolDock({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xs),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      top: false,
      minimum: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: SurfaceTheme(
          child: Material(
            color: theme.cardTheme.color ?? theme.colorScheme.surface,
            borderRadius: AppRadii.roundedCardLarge,
            clipBehavior: Clip.antiAlias,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// A row of [DockTool]s that scrolls when it does not fit.
class ToolDockRow extends StatelessWidget {
  const ToolDockRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: DockTool.heightFor(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        children: children,
      ),
    );
  }
}

/// Icon over label; the active tool sits on the grey fill.
class DockTool extends StatelessWidget {
  const DockTool({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.isDestructive = false,
    this.minWidth = 56,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isActive;
  final bool isDestructive;
  final double minWidth;

  /// Row height that still fits the label at large text sizes.
  static double heightFor(BuildContext context) =>
      40 + MediaQuery.textScalerOf(context).scale(12) * 1.4;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    Color fg = isDestructive
        ? docColors.destructiveText
        : Theme.of(context).colorScheme.onSurface;
    if (onTap == null) fg = fg.withValues(alpha: 0.38);

    return Semantics(
      button: true,
      label: label,
      selected: isActive,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          color: isActive ? docColors.surfaceSubdued : Colors.transparent,
          borderRadius: AppRadii.roundedInput,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: minWidth,
                minHeight: heightFor(context),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: minWidth == 0 ? 0 : 4,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(icon, size: 22, color: fg),
                    const SizedBox(height: 4),
                    // Shrinks instead of cutting the word when space is short.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: AppTypography.labelSm.copyWith(
                          color: fg,
                          fontWeight: isActive
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
