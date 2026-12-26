import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Informational micro-banner featuring an icon container, title, subtitle, and trailing status chip.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailingChip,
    this.onTap,
    this.isDestructive = false,
    this.isWarning = false,
    this.actionLabel,
    this.onActionPressed,
    this.subtitleMaxLines = 1,
  });

  final String title;
  final String subtitle;
  final Widget icon;
  final Widget? trailingChip;
  final VoidCallback? onTap;
  final bool isDestructive;
  final bool isWarning;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final int subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color bg = isDestructive
        ? docColors.destructiveTint
        : isWarning
        ? docColors.goldTint
        : (Theme.of(context).cardTheme.color ?? docColors.controlFill);
    final Color iconBoxColor = isDestructive
        ? docColors.destructiveText
        : isWarning
        ? docColors.gold
        : docColors.surfaceSubdued;
    final Color iconColor = isDestructive
        ? docColors.destructiveTint
        : isWarning
        ? AppColors.textPrimary
        : Theme.of(context).colorScheme.onSurface;
    final Color actionColor = isDestructive
        ? docColors.destructiveText
        : isWarning
        ? docColors.goldText
        : docColors.link;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBoxColor,
                  borderRadius: AppRadii.roundedTile,
                ),
                alignment: Alignment.center,
                child: IconTheme(
                  data: IconThemeData(color: iconColor, size: 20),
                  child: icon,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTypography.headlineSm.copyWith(
                        fontSize: 15,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                      maxLines: subtitleMaxLines,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (actionLabel != null && onActionPressed != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: TextButton(
                          onPressed: onActionPressed,
                          style: TextButton.styleFrom(
                            foregroundColor: actionColor,
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: Text(
                            actionLabel!,
                            style: AppTypography.labelMd.copyWith(
                              color: actionColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailingChip != null) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                trailingChip!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
