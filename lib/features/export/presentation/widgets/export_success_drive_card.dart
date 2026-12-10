import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

/// Card shown on [ExportSuccessScreen] offering Drive backup or queued status.
class ExportSuccessDriveCard extends StatelessWidget {
  const ExportSuccessDriveCard({super.key, required this.alreadyQueued});

  final bool alreadyQueued;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
        boxShadow: AppShadows.level1,
      ),
      child: alreadyQueued
          ? const Center(
              child: StatusChip(
                label: 'Added to your Drive backup queue',
                variant: StatusChipVariant.success,
              ),
            )
          : Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    borderRadius: AppRadii.roundedInput,
                  ),
                  child: const Icon(
                    Symbols.cloud_upload_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Back up this file to Google Drive',
                    style: AppTypography.labelMd.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextActionButton(
                  label: 'Upload',
                  onPressed: () => showAppSnackbar(
                    context: context,
                    message: 'Upload is coming later',
                  ),
                ),
              ],
            ),
    );
  }
}
