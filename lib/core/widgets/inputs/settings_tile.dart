import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Single interactive setting row supporting trailing chevrons, value labels, or switches.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.onTap,
    this.trailing,
    this.valueText,
    this.isEnabled = true,
    this.onDisabledTap,
    this.isDestructive = false,
  });

  final String title;
  final String? subtitle;
  final Widget? icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? valueText;
  final bool isEnabled;
  final VoidCallback? onDisabledTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color textColor = isDestructive
        ? docColors.destructiveText
        : (isEnabled
              ? Theme.of(context).colorScheme.onSurface
              : context.mutedText.withValues(alpha: 0.6));

    final Color iconBg = isDestructive
        ? docColors.destructiveTint
        : docColors.surfaceSubdued;

    final Color iconColor = isDestructive
        ? docColors.destructiveText
        : (isEnabled
              ? Theme.of(context).colorScheme.onSurface
              : context.mutedText);

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.6,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: InkWell(
          onTap: isEnabled ? onTap : onDisabledTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 10,
            ),
            child: Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: AppRadii.roundedTile,
                    ),
                    alignment: Alignment.center,
                    child: IconTheme(
                      data: IconThemeData(color: iconColor, size: 20),
                      child: icon!,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppTypography.rowTitle.copyWith(
                          color: textColor,
                        ),
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTypography.bodySm.copyWith(
                            color: context.mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (valueText != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 104),
                    child: Text(
                      valueText!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppTypography.bodyMd.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ] else if (onTap != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Symbols.chevron_right_rounded,
                    color: context.mutedText,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
