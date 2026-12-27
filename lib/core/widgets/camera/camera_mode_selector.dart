import 'package:flutter/material.dart';
import '../../constants/app_durations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../../features/camera/application/camera_mode.dart';

export '../../../features/camera/application/camera_mode.dart';

/// Strip of modes above the shutter. The chosen one stands in the middle, the
/// others on both sides of it.
class CameraModeSelector extends StatefulWidget {
  const CameraModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeSelected,
    this.modes = inOrder,
  });

  /// Document in the middle, three modes on each side.
  static const List<CameraMode> inOrder = <CameraMode>[
    CameraMode.idCard,
    CameraMode.book,
    CameraMode.photo,
    CameraMode.document,
    CameraMode.ocrText,
    CameraMode.signature,
    CameraMode.qrScanner,
  ];

  /// Height that can be tapped; the chips themselves are lower.
  static const double height = 48;

  final CameraMode selectedMode;
  final ValueChanged<CameraMode> onModeSelected;
  final List<CameraMode> modes;

  @override
  State<CameraModeSelector> createState() => _CameraModeSelectorState();
}

class _CameraModeSelectorState extends State<CameraModeSelector> {
  final Map<CameraMode, GlobalKey> _keys = <CameraMode, GlobalKey>{};
  double? _width;

  @override
  void didUpdateWidget(covariant CameraModeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMode != widget.selectedMode) {
      _centre(AppDurations.normal);
    }
  }

  void _centre(Duration duration) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? chip = _keys[widget.selectedMode]?.currentContext;
        if (!mounted || chip == null) return;
        final bool isStill =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        Scrollable.ensureVisible(
          chip,
          alignment: 0.5,
          duration: isStill ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
        );
      });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: CameraModeSelector.height,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          if (_width != box.maxWidth) {
            _width = box.maxWidth;
            _centre(Duration.zero);
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // Room for the first and the last chip to reach the middle.
            padding: EdgeInsets.symmetric(horizontal: box.maxWidth / 2),
            child: Row(
              children: <Widget>[
                for (final CameraMode mode in widget.modes) _chip(mode),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _chip(CameraMode mode) {
    final bool isSelected = mode == widget.selectedMode;
    return Semantics(
      key: _keys.putIfAbsent(mode, GlobalKey.new),
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: () => widget.onModeSelected(mode),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: CameraModeSelector.height,
          constraints: const BoxConstraints(minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: AppDurations.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.cameraAccent
                  : Colors.white.withValues(alpha: 0.12),
              borderRadius: AppRadii.roundedPill,
            ),
            child: Text(
              mode.label,
              maxLines: 1,
              style: AppTypography.labelSm.copyWith(
                color: isSelected ? AppColors.textPrimary : Colors.white,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
