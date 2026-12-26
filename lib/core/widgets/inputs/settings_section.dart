import 'package:flutter/material.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/surface_theme.dart';

/// Card container grouping related settings tiles under a small section header.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
    this.titleColor,
    this.isInset = true,
  });

  final String title;
  final List<Widget> children;
  final Color? titleColor;

  /// Adds the screen margin. Turn off inside a list that already has one.
  final bool isInset;

  @override
  Widget build(BuildContext context) {
    final Color headerColor =
        titleColor ?? Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            isInset ? AppSpacing.xl : AppSpacing.sm,
            isInset ? AppSpacing.xl : AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.sm,
          ),
          child: Text(
            title,
            style: AppTypography.labelSm.copyWith(
              color: headerColor,
              fontSize: 13,
            ),
          ),
        ),
        Container(
          margin: EdgeInsets.symmetric(
            horizontal: isInset ? AppSpacing.screenMargin : 0,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: AppRadii.roundedCardLarge,
          ),
          clipBehavior: Clip.antiAlias,
          child: SurfaceTheme(
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
