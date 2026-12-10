import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';

/// Destructive confirmation dialog to move selected documents to Trash.
class BulkDeleteDialog {
  BulkDeleteDialog._();

  static Future<bool> show(
    BuildContext context, {
    required Set<String> documentIds,
    bool exitSelectionOnDelete = true,
  }) async {
    final int count = documentIds.length;
    if (count == 0) return false;

    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final String title = count == 1
        ? 'Move 1 document to Trash?'
        : 'Move $count documents to Trash?';

    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: title,
      message: 'You can restore them from Trash within 30 days.',
      confirmLabel: 'Move to Trash',
      cancelLabel: AppStrings.cancel,
      isDestructive: true,
    );

    if (confirmed != true) return false;

    final LibraryStoreNotifier store = container.read(
      libraryStoreProvider.notifier,
    );
    store.deleteDocuments(documentIds);
    if (exitSelectionOnDelete) {
      container.read(selectionProvider.notifier).clear();
    }

    if (context.mounted) {
      showAppSnackbar(
        context: context,
        message: count == 1
            ? '1 document moved to Trash'
            : '$count documents moved to Trash',
        onUndo: () => store.undoLastAction(),
      );
    }
    return true;
  }
}
