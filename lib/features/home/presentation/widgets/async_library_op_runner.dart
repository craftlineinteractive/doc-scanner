import 'package:flutter/material.dart';

import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../domain/library_types.dart';

/// Runs a heavy asynchronous library operation (`merge` or `duplicate`) inside
/// the shared non-dismissable [JobProgressDialog] with cooperative cancellation.
///
/// Returns the result on success, or `null` if cancelled or failed (errors are
/// surfaced by the app-level failure snackbar listener; never shows a success
/// toast on cancel or failure).
Future<T?> runAsyncLibraryOpWithProgress<T>({
  required BuildContext hostContext,
  required String title,
  required String subtitle,
  required Future<T> Function(CancellationToken cancelToken) action,
}) async {
  final CancellationToken cancelToken = CancellationToken();
  bool dialogOpen = true;

  showDialog<void>(
    context: hostContext,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => JobProgressDialog(
      title: title,
      progress: 0.45,
      subtitle: subtitle,
      onCancel: () {
        cancelToken.cancel();
        if (dialogOpen) {
          dialogOpen = false;
          Navigator.of(dialogContext, rootNavigator: true).pop();
        }
      },
    ),
  );

  try {
    return await action(cancelToken);
  } catch (_) {
    return null;
  } finally {
    if (dialogOpen && hostContext.mounted) {
      dialogOpen = false;
      Navigator.of(hostContext, rootNavigator: true).pop();
    }
  }
}
