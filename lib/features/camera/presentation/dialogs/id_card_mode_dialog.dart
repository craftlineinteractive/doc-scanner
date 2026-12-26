import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/id_scan_sides.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';

/// Modal dialog allowing the user to select between Single Side or Both Sides ID card scan.
class IdCardModeDialog extends StatelessWidget {
  const IdCardModeDialog({
    super.key,
    required this.currentSides,
    required this.onSelected,
  });

  final IdScanSides currentSides;
  final ValueChanged<IdScanSides> onSelected;

  static Future<IdScanSides?> show(
    BuildContext context, {
    required IdScanSides currentSides,
    required ValueChanged<IdScanSides> onSelected,
  }) {
    return showDialog<IdScanSides>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) =>
          IdCardModeDialog(currentSides: currentSides, onSelected: onSelected),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Scan ID Card',
      content: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final IdScanSides sides in IdScanSides.values) ...<Widget>[
            if (sides != IdScanSides.values.first)
              const SizedBox(width: AppSpacing.md),
            Expanded(child: _buildOptionCard(context, sides: sides)),
          ],
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildOptionCard(BuildContext context, {required IdScanSides sides}) {
    final DocColors docColors = context.docColors;
    final bool isSelected = sides == currentSides;
    final Color fg = isSelected
        ? docColors.onAccent
        : Theme.of(context).colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? docColors.accentButton : docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedCard,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            onSelected(sides);
            Navigator.of(context).pop(sides);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _buildIllustration(sides),
                const SizedBox(height: AppSpacing.md),
                Text(
                  sides.title,
                  style: AppTypography.headlineSm.copyWith(
                    fontSize: 15,
                    color: fg,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  sides.subtitle,
                  style: AppTypography.bodySm.copyWith(
                    color: isSelected
                        ? fg.withValues(alpha: 0.8)
                        : context.mutedText,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIllustration(IdScanSides sides) {
    if (sides == IdScanSides.single) {
      return Container(
        width: 56,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: <Widget>[
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Symbols.person_rounded,
                size: 10,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 3,
                    width: 18,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    height: 2,
                    width: 12,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Both sides: overlapping front & back cards
    return SizedBox(
      width: 56,
      height: 38,
      child: Stack(
        children: <Widget>[
          Positioned(
            top: 0,
            right: 2,
            child: Container(
              width: 44,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.switchOff,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 2,
            child: Container(
              width: 44,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        height: 2.5,
                        width: 14,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 2),
                      Container(
                        height: 2,
                        width: 9,
                        color: Colors.grey.shade300,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
