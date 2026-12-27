import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/scan_filter.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';

/// Control panels for Adjust screen: filter dropdown, 3 tools, crop toggle, and action buttons.
class AdjustControls extends StatelessWidget {
  const AdjustControls({
    super.key,
    required this.currentFilter,
    required this.showCropAfterCapture,
    required this.onOpenFilters,
    required this.onRotate,
    required this.onOpenCropShape,
    required this.onOpenDocName,
    required this.onToggleCropAfterCapture,
    required this.onRetake,
    required this.onContinue,
    this.isBusy = false,
  });

  final ScanFilter currentFilter;
  final bool showCropAfterCapture;
  final VoidCallback onOpenFilters;
  final VoidCallback onRotate;
  final VoidCallback onOpenCropShape;
  final VoidCallback onOpenDocName;
  final ValueChanged<bool> onToggleCropAfterCapture;
  final VoidCallback onRetake;
  final VoidCallback? onContinue;

  /// The flat page is being made.
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Filter selection row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Filter',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.darkTextMuted,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: InkWell(
                  onTap: onOpenFilters,
                  borderRadius: AppRadii.roundedPill,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: AppRadii.roundedPill,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            currentFilter.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMd.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Symbols.keyboard_arrow_down_rounded,
                          color: Colors.white70,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Tools row (Rotate, Crop, Doc Name)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _ToolItem(
                    icon: Symbols.rotate_right_rounded,
                    label: 'Rotate',
                    onTap: onRotate,
                  ),
                ),
                Expanded(
                  child: _ToolItem(
                    icon: Symbols.crop_rounded,
                    label: 'Crop',
                    onTap: onOpenCropShape,
                  ),
                ),
                Expanded(
                  child: _ToolItem(
                    icon: Symbols.edit_note_rounded,
                    label: 'Doc Name',
                    onTap: onOpenDocName,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Show crop screen after every capture toggle row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.settings_rounded,
                      size: 16,
                      color: AppColors.darkTextMuted,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Show crop screen after every capture',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.darkTextMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PillSwitch(
                value: showCropAfterCapture,
                onChanged: onToggleCropAfterCapture,
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Retake & Continue action buttons
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(label: 'Retake', onPressed: onRetake),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Continue',
                  isLoading: isBusy,
                  onPressed: onContinue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _ToolItem extends StatelessWidget {
  const _ToolItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.roundedInput,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTypography.labelSm.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
