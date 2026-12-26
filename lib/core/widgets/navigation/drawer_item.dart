import 'package:flutter/material.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Single item row inside the navigation drawer with a neutral icon tile and label.
class DrawerItem extends StatelessWidget {
  const DrawerItem({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.backgroundColor,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color fg = iconColor ?? Theme.of(context).colorScheme.onSurface;
    final Color bg = backgroundColor ?? docColors.surfaceSubdued;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedInput,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 6,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadii.roundedTile,
                ),
                alignment: Alignment.center,
                child: IconTheme(
                  data: IconThemeData(color: fg, size: 20),
                  child: icon,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.rowTitle.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
