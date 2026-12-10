import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/restore_controller.dart';

/// Non-dismissable modal progress dialog shown while restoring from Google Drive.
class RestoreProgressDialog extends ConsumerWidget {
  const RestoreProgressDialog({super.key, this.onFinishedContext});

  /// Outer navigator context used to show completion snackbar after pop.
  final BuildContext? onFinishedContext;

  /// Shows the non-dismissable dialog and listens for completion/cancellation.
  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RestoreProgressDialog(onFinishedContext: context),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    ref.listen<RestoreJobState>(restoreControllerProvider, (
      RestoreJobState? previous,
      RestoreJobState next,
    ) {
      if (!context.mounted) return;
      if (next is RestoreSuccess) {
        Navigator.of(context).pop();
        final BuildContext? hostCtx = onFinishedContext;
        if (hostCtx != null && hostCtx.mounted) {
          showAppSnackbar(context: hostCtx, message: 'Restore complete');
        }
      } else if (next is RestoreCancelled) {
        Navigator.of(context).pop();
        final BuildContext? hostCtx = onFinishedContext;
        if (hostCtx != null && hostCtx.mounted) {
          showAppSnackbar(context: hostCtx, message: 'Restore cancelled');
        }
      }
    });

    final RestoreJobState jobState = ref.watch(restoreControllerProvider);
    final int done = jobState is RestoreRunning ? jobState.done : 12;
    final int total = jobState is RestoreRunning ? jobState.total : 42;
    final double progress = jobState is RestoreRunning
        ? jobState.progress
        : (done / total);
    final int percent = (progress * 100).round().clamp(0, 100);

    return PopScope(
      canPop: false,
      child: AppDialog(
        title: 'Restoring backup...',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Restoring $done of $total documents...',
              style: AppTypography.bodyMd.copyWith(color: onSurface),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: AppRadii.roundedPill,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: docColors.primaryTint,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$percent%',
              style: AppTypography.labelMd.copyWith(color: muted),
            ),
          ],
        ),
        actions: <Widget>[
          TextActionButton(
            label: 'Cancel',
            color: muted,
            onPressed: () {
              ref.read(restoreControllerProvider.notifier).cancel();
            },
          ),
        ],
      ),
    );
  }
}
