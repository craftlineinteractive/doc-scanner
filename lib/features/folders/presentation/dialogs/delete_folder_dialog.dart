import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../home/application/library_store.dart';

/// Destructive confirmation helper for moving a folder & its documents to Trash.
class DeleteFolderDialog {
  DeleteFolderDialog._();

  static Future<bool> show(
    BuildContext context, {
    required ScanFolder folder,
    required int itemCount,
  }) async {
    final String message;
    if (itemCount == 0) {
      message = 'This folder is empty.';
    } else if (itemCount == 1) {
      message =
          '1 document will be moved to Trash. This can be undone for 30 days.';
    } else {
      message =
          '$itemCount documents will be moved to Trash. This can be undone for 30 days.';
    }

    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: "Delete '${folder.name}'?",
      message: message,
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      isDestructive: true,
    );

    if (confirmed != true) return false;
    final LibraryStoreNotifier store = container.read(
      libraryStoreProvider.notifier,
    );
    store.deleteFolder(folder.id);
    if (context.mounted) {
      showAppSnackbar(
        context: context,
        message: "Deleted '${folder.name}'",
        onUndo: () => store.undoLastAction(),
      );
    }
    return true;
  }
}
