import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/chips/status_chip.dart';

/// Selectable destination folder row inside [MoveToFolderSheet].
class DestinationFolderRow extends StatelessWidget {
  const DestinationFolderRow({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.tintColor,
    required this.title,
    required this.subtitle,
    required this.isCurrent,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final Color tintColor;
  final String title;
  final String subtitle;
  final bool isCurrent;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: tintColor,
            borderRadius: AppRadii.roundedInput,
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: accentColor, size: 20),
        ),
        title: Row(
          children: <Widget>[
            Flexible(
              child: Text(
                title,
                style: AppTypography.bodyLg.copyWith(
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isCurrent) ...<Widget>[
              const SizedBox(width: AppSpacing.xs),
              const StatusChip(
                label: 'Current',
                variant: StatusChipVariant.neutral,
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
        ),
        trailing: Icon(
          isSelected
              ? Symbols.radio_button_checked_rounded
              : Symbols.radio_button_unchecked_rounded,
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : AppColors.textMuted,
        ),
        onTap: onTap,
      ),
    );
  }
}
