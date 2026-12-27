import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/shutter_button.dart';
import '../../../../core/widgets/camera/camera_mode_selector.dart';

/// Modes above, then Auto/Manual, the shutter in the exact middle of the
/// screen, and the last page or the gallery.
class CameraBottomControls extends StatelessWidget {
  const CameraBottomControls({
    super.key,
    required this.selectedMode,
    required this.onModeSelected,
    required this.onShutterTap,
    required this.onGalleryTap,
    required this.isAuto,
    required this.onAutoTap,
    this.lastPage,
    this.isBusy = false,
  });

  /// Without the space the phone keeps free at the bottom.
  static const double height = CameraModeSelector.height + _rowHeight;
  static const double _rowHeight = 92;

  final CameraMode selectedMode;
  final ValueChanged<CameraMode> onModeSelected;
  final VoidCallback onShutterTap;
  final VoidCallback onGalleryTap;

  /// Photos are taken by themselves.
  final bool isAuto;
  final VoidCallback onAutoTap;

  /// The page taken last; stands in place of the gallery button.
  final Widget? lastPage;

  /// A photo is being taken.
  final bool isBusy;

  /// Signatures are always taken by hand, codes always by themselves.
  static bool hasAuto(CameraMode mode) =>
      mode != CameraMode.signature && mode != CameraMode.qrScanner;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CameraModeSelector(
              selectedMode: selectedMode,
              onModeSelected: onModeSelected,
            ),
            SizedBox(
              height: _rowHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                // Equal sides keep the middle in the middle.
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: hasAuto(selectedMode)
                            ? _buildAutoChip()
                            : const SizedBox.shrink(),
                      ),
                    ),
                    _buildCenterAction(),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: lastPage ?? _buildGalleryButton(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutoChip() {
    return Semantics(
      button: true,
      label: isAuto ? 'Automatic photos' : 'Photos by hand',
      excludeSemantics: true,
      onTap: onAutoTap,
      child: GestureDetector(
        onTap: onAutoTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 48,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: AppRadii.roundedPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isAuto
                        ? Symbols.timelapse_rounded
                        : Symbols.touch_app_rounded,
                    size: 16,
                    color: AppColors.cameraAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAuto ? 'AUTO' : 'MANUAL',
                    style: AppTypography.labelSm.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterAction() {
    if (selectedMode == CameraMode.qrScanner) {
      return Semantics(
        button: true,
        label: 'Scan QR code',
        child: Material(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: AppRadii.roundedPill,
          child: InkWell(
            onTap: onShutterTap,
            borderRadius: AppRadii.roundedPill,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(borderRadius: AppRadii.roundedPill),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.cameraDetection,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Auto Detect',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: isBusy ? 0.5 : 1,
      child: ShutterButton(size: 72, onTap: onShutterTap),
    );
  }

  Widget _buildGalleryButton() {
    return Tooltip(
      message: 'Gallery',
      child: InkResponse(
        onTap: onGalleryTap,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 44,
                height: 44,
                child: const Icon(
                  Symbols.photo_library_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
