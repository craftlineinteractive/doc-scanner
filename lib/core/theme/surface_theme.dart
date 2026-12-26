import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'doc_colors.dart';

/// Marks its child as sitting on a white surface (sheet, dialog or card), so
/// fields, chips and secondary buttons inside use the grey fill, not white.
class SurfaceTheme extends StatelessWidget {
  const SurfaceTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DocColors docColors = context.docColors;
    if (docColors.controlFill == docColors.surfaceSubdued) return child;
    final DocColors onSurface = docColors.copyWith(
      controlFill: docColors.surfaceSubdued,
    );
    return Theme(
      data: theme.copyWith(
        extensions: <ThemeExtension<dynamic>>[onSurface],
        inputDecorationTheme: AppTheme.inputThemeFor(
          fill: onSurface.controlFill,
          docColors: onSurface,
          text: theme.colorScheme.onSurface,
          muted: theme.colorScheme.onSurfaceVariant,
        ),
        chipTheme: AppTheme.chipThemeFor(
          fill: onSurface.controlFill,
          docColors: onSurface,
          text: theme.colorScheme.onSurface,
        ),
      ),
      child: child,
    );
  }
}
