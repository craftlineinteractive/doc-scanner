import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/text_action_button.dart';
import 'app_dialog.dart';

/// Shared non-dismissable progress dialog used by Export and PDF Tools.
class JobProgressDialog extends StatelessWidget {
  const JobProgressDialog({
    super.key,
    required this.title,
    required this.progress,
    required this.subtitle,
    required this.onCancel,
  });

  final String title;
  final double progress;
  final String subtitle;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final int percent = (progress * 100).round().clamp(0, 100);
    return PopScope(
      canPop: false,
      child: AppDialog(
        title: title,
        content: Semantics(
          liveRegion: true,
          label: '$title $percent percent',
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: AppRadii.roundedPill,
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: context.docColors.hairline,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      Text(
                        subtitle,
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '$percent%',
                        style: AppTypography.labelMd.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextActionButton(
            label: 'Cancel',
            color: AppColors.textMuted,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// Shared failure dialog with Close and Try again actions.
class JobFailedDialog extends StatelessWidget {
  const JobFailedDialog({
    super.key,
    required this.title,
    required this.reason,
    required this.onClose,
    required this.onRetry,
  });

  final String title;
  final String reason;
  final VoidCallback onClose;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: AppDialog(
        icon: Icon(
          Symbols.error_rounded,
          color: context.docColors.destructive,
          size: 32,
        ),
        title: title,
        content: Text(
          reason,
          style: AppTypography.bodyMd.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: <Widget>[
          TextActionButton(
            label: 'Close',
            color: AppColors.textMuted,
            onPressed: onClose,
          ),
          TextActionButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}
