import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/tool_job_controller.dart';
import '../../domain/tool_job.dart';
import '../screens/tool_result_screen.dart';

/// Modal progress and error dialog driven by [toolJobControllerProvider].
class SimulatedJobDialog extends ConsumerWidget {
  const SimulatedJobDialog({super.key});

  /// Starts [toolJobControllerProvider] and presents progress until completion.
  static Future<void> run(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required ToolResult result,
    int pageCount = 6,
  }) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    ref.read(toolJobControllerProvider.notifier).start(
          label: label,
          result: result,
          pageCount: pageCount,
        );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: const SimulatedJobDialog(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<ToolJobState>(toolJobControllerProvider, (_, ToolJobState next) {
      if (next is ToolJobSuccess && context.mounted) {
        final NavigatorState nav = Navigator.of(context);
        nav.pop();
        Navigator.of(nav.context).push(
          MaterialPageRoute<void>(
            builder: (_) => ToolResultScreen(result: next.result),
          ),
        );
      }
    });

    final ToolJobState job = ref.watch(toolJobControllerProvider);

    if (job is ToolJobFailed) {
      return JobFailedDialog(
        title: 'Operation failed',
        reason: job.reason,
        onClose: () {
          ref.read(toolJobControllerProvider.notifier).reset();
          Navigator.of(context).pop();
        },
        onRetry: () => ref.read(toolJobControllerProvider.notifier).retry(),
      );
    }

    final ToolJobRunning running = job is ToolJobRunning
        ? job
        : const ToolJobRunning(progress: 0.0, label: 'Processing...');
    final int percent = (running.progress * 100).round().clamp(0, 100);

    return JobProgressDialog(
      title: running.label,
      progress: running.progress,
      subtitle: '$percent% complete',
      onCancel: () {
        ref.read(toolJobControllerProvider.notifier).cancel();
        final NavigatorState nav = Navigator.of(context);
        nav.pop();
        showAppSnackbar(
          context: nav.context,
          message: 'Operation cancelled',
        );
      },
    );
  }
}
