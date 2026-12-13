import 'package:flutter/material.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../domain/tag.dart';

/// Destructive confirmation dialog before deleting a tag.
class DeleteTagDialog {
  DeleteTagDialog._();

  static Future<bool> show(
    BuildContext context, {
    required Tag tag,
    required int documentCount,
  }) async {
    final String message;
    if (documentCount == 0) {
      message = 'No documents use this tag.';
    } else if (documentCount == 1) {
      message =
          'It will be removed from 1 document. The document itself is not deleted.';
    } else {
      message =
          'It will be removed from $documentCount documents. The documents themselves are not deleted.';
    }

    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: "Delete tag '${tag.name}'?",
      message: message,
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      isDestructive: true,
    );
    return confirmed == true;
  }
}
