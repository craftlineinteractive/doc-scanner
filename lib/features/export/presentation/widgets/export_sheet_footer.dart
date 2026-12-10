import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../domain/export_format.dart';
import '../../domain/file_name_validator.dart';

/// Validated filename input with read-only extension suffix and size readout.
class ExportFileNameSection extends StatelessWidget {
  const ExportFileNameSection({
    super.key,
    required this.controller,
    required this.format,
    required this.validation,
    required this.showError,
    required this.estimatedLabel,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ExportFormat format;
  final NameValidationResult validation;
  final bool showError;
  final String estimatedLabel;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: controller,
          maxLength: FileNameValidator.maxLength,
          textInputAction: TextInputAction.done,
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: 'File name',
            counterText:
                '${controller.text.length}/${FileNameValidator.maxLength}',
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Text(
                format.dotExtension,
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            errorText: showError ? validation.errorMessage : null,
            errorMaxLines: 2,
            errorStyle: AppTypography.bodySm.copyWith(
              color: docColors.destructive,
            ),
            border: OutlineInputBorder(borderRadius: AppRadii.roundedInput),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Estimated size: $estimatedLabel',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Sticky destination action bar at the bottom of [ExportSheet].
class ExportActionButtons extends StatelessWidget {
  const ExportActionButtons({
    super.key,
    required this.canSubmit,
    required this.onSaveDevice,
    required this.onShare,
    required this.onUploadDrive,
  });

  final bool canSubmit;
  final VoidCallback onSaveDevice;
  final VoidCallback onShare;
  final VoidCallback onUploadDrive;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          child: SecondaryButton(
            label: 'Save to device',
            onPressed: canSubmit ? onSaveDevice : null,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: SecondaryButton(
            label: 'Share',
            onPressed: canSubmit ? onShare : null,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            label: 'Upload to Drive',
            onPressed: canSubmit ? onUploadDrive : null,
          ),
        ),
      ],
    );
  }
}
