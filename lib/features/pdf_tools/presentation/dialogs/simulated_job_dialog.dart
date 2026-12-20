import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../../../core/widgets/dialogs/low_storage_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../system_states/domain/storage_check.dart';
import '../../application/tool_job_controller.dart';
import '../../domain/tool_job.dart';
import '../screens/tool_result_screen.dart';

/// Modal progress and error dialog driven by [toolJobControllerProvider].
class SimulatedJobDialog extends ConsumerStatefulWidget {
  const SimulatedJobDialog({
    super.key,
    required this.label,
    required this.result,
    required this.pageCount,
  });

  final String label;
  final ToolResult result;
  final int pageCount;

  /// Starts [toolJobControllerProvider] and presents progress until completion.
  static Future<void> run(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required ToolResult result,
    int pageCount = 6,
    String screenTitle = 'PDF Tools',
  }) {
    return runWithContext(
      context,
      label: label,
      result: result,
      pageCount: pageCount,
      screenTitle: screenTitle,
    );
  }

  /// Starts [toolJobControllerProvider] using a mounted [BuildContext] only
  /// (safe after closing a modal sheet or menu).
  static Future<void> runWithContext(
    BuildContext context, {
    required String label,
    required ToolResult result,
    int pageCount = 6,
    String screenTitle = 'PDF Tools',
  }) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final double requiredMb = pageCount * 0.5;
    final double? freeMb = container.read(effectiveFreeMbProvider);
    if (!hasEnoughSpace(requiredMb, freeMb)) {
      await LowStorageDialog.show(
        context,
        shortfall: shortfallMb(requiredMb, freeMb),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: SimulatedJobDialog(
          label: label,
          result: result,
          pageCount: pageCount,
        ),
      ),
    );
    if (!context.mounted) return;
    final ToolJobState finalState = container.read(toolJobControllerProvider);
    if (finalState is ToolJobSuccess) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ToolResultScreen(
            result: finalState.result,
            screenTitle: screenTitle,
          ),
        ),
      );
    }
  }

  @override
  ConsumerState<SimulatedJobDialog> createState() => _SimulatedJobDialogState();
}

class _SimulatedJobDialogState extends ConsumerState<SimulatedJobDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(toolJobControllerProvider.notifier).start(
            label: widget.label,
            result: widget.result,
            pageCount: widget.pageCount,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ToolJobState>(toolJobControllerProvider, (_, ToolJobState next) {
      if (next is ToolJobSuccess && mounted) {
        Navigator.of(context).pop();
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
        : ToolJobRunning(progress: 0.0, label: widget.label);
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
