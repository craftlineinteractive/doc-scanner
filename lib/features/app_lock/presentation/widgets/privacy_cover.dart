import 'package:flutter/material.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/brand/app_logo.dart';

/// Full-screen privacy cover shown in inactive/paused lifecycle states when enabled.
/// Note: On Android, a Flutter overlay is not reliable for the OS recent-apps snapshot;
/// the logic phase must set WindowManager.LayoutParams.FLAG_SECURE natively.
class PrivacyCover extends StatelessWidget {
  const PrivacyCover({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const AppLogo(size: 80),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Doc Scanner',
              style: AppTypography.headlineLg.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
