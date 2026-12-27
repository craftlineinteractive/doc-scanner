import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Horizontal spirit level indicator showing a balance line with center bubble.
class SpiritLevelWidget extends StatelessWidget {
  const SpiritLevelWidget({super.key, this.x});

  /// Lean to the side, -1 to 1; 0 is level. `null` for the sample picture.
  final double? x;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: IgnorePointer(
        child: Container(
          width: 192,
          height: 2,
          color: Colors.white.withValues(alpha: 0.4),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned(
                // Higher than the line it sits on.
                top: x == null ? 0 : -4,
                bottom: x == null ? 0 : -4,
                left: 80 - ((x ?? 0) * 240).clamp(-80.0, 80.0),
                child: Container(
                  width: 32,
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 1,
                    ),
                    color: Colors.black.withValues(alpha: 0.4),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: (x ?? 0).abs() < 0.03
                          ? AppColors.cameraDetection
                          : AppColors.cameraAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
