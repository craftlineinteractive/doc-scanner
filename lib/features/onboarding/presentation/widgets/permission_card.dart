import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_shadows.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/theme/doc_colors.dart';
import '../../../../../core/widgets/chips/status_chip.dart';
import '../../application/permissions_provider.dart';

/// Card presenting a single permission rationale and current status chip.
class PermissionCard extends StatelessWidget {
  const PermissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.reason,
    required this.defaultBadgeLabel,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String reason;
  final String defaultBadgeLabel;
  final PermissionStatus status;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color cardBg = Theme.of(context).cardTheme.color ?? Colors.white;
    final Color textColor = Theme.of(context).colorScheme.onSurface;

    final String chipLabel;
    final StatusChipVariant chipVariant;
    switch (status) {
      case PermissionStatus.granted:
        chipLabel = 'Allowed';
        chipVariant = StatusChipVariant.success;
        break;
      case PermissionStatus.denied:
      case PermissionStatus.permanentlyDenied:
        chipLabel = 'Denied';
        chipVariant = StatusChipVariant.destructive;
        break;
      case PermissionStatus.notAsked:
        chipLabel = defaultBadgeLabel;
        chipVariant = defaultBadgeLabel == 'Required'
            ? StatusChipVariant.primary
            : StatusChipVariant.neutral;
        break;
    }

    return Semantics(
      container: true,
      label: '$title, $chipLabel. $reason',
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: AppRadii.roundedCard,
          border: Border.all(
            color: status == PermissionStatus.denied
                ? docColors.destructive.withValues(alpha: 0.35)
                : docColors.hairline,
          ),
          boxShadow: AppShadows.level1,
        ),
        padding: AppSpacing.cardPaddingLg,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: status == PermissionStatus.denied
                    ? docColors.destructiveTint
                    : docColors.primaryTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: status == PermissionStatus.denied
                    ? docColors.destructive
                    : Theme.of(context).colorScheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: AppTypography.headlineSm.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      StatusChip(label: chipLabel, variant: chipVariant),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    reason,
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
