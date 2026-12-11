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
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color bg = isDestructive
        ? docColors.destructiveTint.withValues(alpha: 0.7)
        : isWarning
        ? docColors.categoryAmberTint.withValues(alpha: 0.85)
        : docColors.primaryTint.withValues(alpha: 0.6);
    final Color borderColor = isDestructive
        ? docColors.destructive.withValues(alpha: 0.25)
        : isWarning
        ? docColors.categoryAmber.withValues(alpha: 0.35)
        : primary.withValues(alpha: 0.12);
    final Color iconBoxColor = isDestructive
        ? docColors.destructive
        : isWarning
        ? docColors.categoryAmber
        : docColors.accentButton;
    final Color actionColor = isDestructive
        ? docColors.destructive
        : isWarning
        ? docColors.categoryAmber
        : primary;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.roundedCard,
        side: BorderSide(color: borderColor),
      ),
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
                  borderRadius: AppRadii.roundedInput,
                ),
                alignment: Alignment.center,
                child: IconTheme(
                  data: const IconThemeData(color: Colors.white, size: 20),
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
                      style: AppTypography.labelMd.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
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
