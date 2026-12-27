import 'package:flutter/material.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';

/// Confirmation dialog for discarding an entire multi-page scan session.
class DiscardScanDialog extends StatelessWidget {
  const DiscardScanDialog({
    super.key,
    required this.pageCount,
    required this.onConfirmDiscard,
  });

  final int pageCount;
  final VoidCallback onConfirmDiscard;

  static Future<bool?> show(
    BuildContext context, {
    required int pageCount,
    required VoidCallback onConfirmDiscard,
  }) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (BuildContext ctx) => DiscardScanDialog(
        pageCount: pageCount,
        onConfirmDiscard: onConfirmDiscard,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Discard this scan?',
      content: Text(
        pageCount == 1
            ? 'The page will be lost.'
            : 'All $pageCount pages will be lost.',
        style: AppTypography.bodyMd.copyWith(color: context.mutedText),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Keep',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        TextActionButton(
          label: 'Discard',
          isDestructive: true,
          onPressed: () {
            onConfirmDiscard();
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}
