import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/export_controller.dart';
import '../../domain/export_format.dart';
import '../../domain/export_job.dart';

/// Non-dismissable modal progress & error dialog tracking active export jobs.
class ExportProgressDialog extends ConsumerWidget {
  const ExportProgressDialog({super.key, this.navigateOnSuccess = true});

  final bool navigateOnSuccess;

  static Future<void> show(
    BuildContext context, {
    bool navigateOnSuccess = true,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          ExportProgressDialog(navigateOnSuccess: navigateOnSuccess),
    );
  }

  String _titleForFormat(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return 'Creating PDF...';
      case ExportFormat.jpg:
        return 'Creating JPG images...';
      case ExportFormat.png:
        return 'Creating PNG images...';
      case ExportFormat.word:
        return 'Creating Word document...';
      case ExportFormat.txt:
        return 'Extracting text...';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<ExportJobState>(exportControllerProvider, (
      _,
      ExportJobState next,
    ) {
      if (next is ExportSuccess && navigateOnSuccess && context.mounted) {
        final NavigatorState nav = Navigator.of(context);
        nav.pop();
        nav.context.push(AppRoutes.exportSuccess);
      }
    });

    final ExportJobState job = ref.watch(exportControllerProvider);

    if (job is ExportFailed) {
      return PopScope(
        canPop: true,
        child: AppDialog(
          icon: Icon(
            Symbols.error_rounded,
            color: context.docColors.destructive,
            size: 32,
          ),
          title: 'Export failed',
          content: Text(
            job.reason,
            style: AppTypography.bodyMd.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          actions: <Widget>[
            TextActionButton(
              label: 'Close',
              color: AppColors.textMuted,
              onPressed: () {
                ref.read(exportControllerProvider.notifier).reset();
                Navigator.of(context).pop();
              },
            ),
            TextActionButton(
              label: 'Try again',
              onPressed: () =>
                  ref.read(exportControllerProvider.notifier).retry(),
            ),
          ],
        ),
      );
    }

    final ExportRunning running = job is ExportRunning
        ? job
        : const ExportRunning(
            progress: 0.0,
            currentPage: 1,
            totalPages: 12,
            format: ExportFormat.pdf,
          );
    final int percent = (running.progress * 100).round().clamp(0, 100);

    return PopScope(
      canPop: false,
      child: AppDialog(
        title: _titleForFormat(running.format),
        content: Semantics(
          liveRegion: true,
          label: 'Exporting, $percent percent',
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: AppRadii.roundedPill,
                  child: LinearProgressIndicator(
                    value: running.progress,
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
                        'Page ${running.currentPage} of ${running.totalPages}',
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
            onPressed: () {
              ref.read(exportControllerProvider.notifier).cancel();
              final NavigatorState nav = Navigator.of(context);
              nav.pop();
              showAppSnackbar(
                context: nav.context,
                message: 'Export cancelled',
              );
            },
          ),
        ],
      ),
    );
  }
}
