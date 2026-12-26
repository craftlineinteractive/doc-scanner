import 'package:flutter/material.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';

/// Confirmation dialog for deleting an individual page from the active scan session.
class DeletePageDialog extends StatelessWidget {
  const DeletePageDialog({
    super.key,
    required this.pageNumber,
    required this.onConfirmDelete,
  });

  final int pageNumber;
  final VoidCallback onConfirmDelete;

  static Future<bool?> show(
    BuildContext context, {
    required int pageNumber,
    required VoidCallback onConfirmDelete,
  }) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (BuildContext ctx) => DeletePageDialog(
        pageNumber: pageNumber,
        onConfirmDelete: onConfirmDelete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Delete this page?',
      content: Text(
        'Page $pageNumber will be removed from this scan.',
        style: AppTypography.bodyMd.copyWith(color: context.mutedText),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        TextActionButton(
          label: 'Delete',
          isDestructive: true,
          onPressed: () {
            onConfirmDelete();
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}
