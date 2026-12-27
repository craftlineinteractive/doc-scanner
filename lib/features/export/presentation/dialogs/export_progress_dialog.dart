import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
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

  void _showResult(BuildContext context) {
    if (!navigateOnSuccess || !context.mounted) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final NavigatorState nav = Navigator.of(context);
    nav.pop();
    nav.context.push(AppRoutes.exportSuccess);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<ExportJobState>(exportControllerProvider, (
      _,
      ExportJobState next,
    ) {
      if (next is ExportSuccess) _showResult(context);
    });

    final ExportJobState job = ref.watch(exportControllerProvider);

    if (job is ExportSuccess) {
      // A short export can be finished before this dialog is first drawn.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showResult(context));
    }
    if (job is ExportFailed) {
      return JobFailedDialog(
        title: 'Export failed',
        reason: job.reason,
        onClose: () {
          ref.read(exportControllerProvider.notifier).reset();
          Navigator.of(context).pop();
        },
        onRetry: () => ref.read(exportControllerProvider.notifier).retry(),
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

    return JobProgressDialog(
      title: _titleForFormat(running.format),
      progress: running.progress,
      subtitle: 'Page ${running.currentPage} of ${running.totalPages}',
      onCancel: () {
        ref.read(exportControllerProvider.notifier).cancel();
        final NavigatorState nav = Navigator.of(context);
        nav.pop();
        showAppSnackbar(context: nav.context, message: 'Export cancelled');
      },
    );
  }
}
