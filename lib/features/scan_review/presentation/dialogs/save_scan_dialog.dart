import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../home/domain/library_types.dart';
import '../../application/save_scan.dart';
import '../../domain/scan_saver.dart';

/// Saves the open scan behind a progress dialog. Gives `null` when it was
/// cancelled or failed; the scan is then untouched and the reason is shown.
Future<ScanDocument?> saveScanWithProgress(
  BuildContext context,
  WidgetRef ref,
) async {
  if (ref.read(saveScanProvider) != null) return null;
  final CancellationToken cancel = CancellationToken();
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  final Future<ScanDocument?> work = ref
      .read(saveScanProvider.notifier)
      .save(cancel: cancel);
  final DialogRoute<void> dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) => _SaveProgressDialog(cancel: cancel),
  );
  navigator.push(dialog).ignore();
  String? problem;
  ScanDocument? saved;
  try {
    saved = await work;
  } on PageNotSaved catch (e) {
    problem = e.message;
  } on AppException catch (e) {
    if (e.failure is! CancelledFailure) {
      final FailureMessage m = userMessage(e.failure);
      problem = '${m.title}: ${m.body}';
    }
  }
  if (dialog.isActive) navigator.removeRoute(dialog);
  if (problem != null && context.mounted) {
    showAppSnackbar(context: context, message: problem);
  }
  return saved;
}

class _SaveProgressDialog extends ConsumerStatefulWidget {
  const _SaveProgressDialog({required this.cancel});

  final CancellationToken cancel;

  @override
  ConsumerState<_SaveProgressDialog> createState() =>
      _SaveProgressDialogState();
}

class _SaveProgressDialogState extends ConsumerState<_SaveProgressDialog> {
  @override
  Widget build(BuildContext context) {
    final SaveProgress? now = ref.watch(saveScanProvider);
    final int all = now?.all ?? 1;
    final int done = now?.done ?? all;
    return JobProgressDialog(
      title: 'Saving your scan',
      progress: done / all,
      subtitle: widget.cancel.isCancelled
          ? 'Stopping...'
          : 'Page ${(done + 1).clamp(1, all)} of $all',
      onCancel: () => setState(widget.cancel.cancel),
    );
  }
}
