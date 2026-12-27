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

    /// Documents in it and in the folders inside it.
    required int itemCount,
  }) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final int inside =
        container
            .read(libraryStoreProvider)
            .withFoldersInside(folder.id)
            .length -
        1;
    final String what = <String>[
      if (inside > 0) '$inside ${inside == 1 ? 'folder' : 'folders'}',
      if (itemCount > 0)
        '$itemCount ${itemCount == 1 ? 'document' : 'documents'}',
    ].join(' and ');
    final String message = what.isEmpty
        ? 'This folder is empty.'
        : '$what will be moved to Trash. This can be undone for 30 days.';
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
