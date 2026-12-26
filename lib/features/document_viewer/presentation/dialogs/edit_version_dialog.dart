import 'package:flutter/material.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';

/// Enum representing version selection when editing a saved document.
enum EditDocumentVersion { original, lastEdited }

/// Dialog asking user which version to edit matching Frame 2.
class EditVersionDialog extends StatefulWidget {
  const EditVersionDialog({super.key, required this.onContinue});

  final ValueChanged<EditDocumentVersion> onContinue;

  static Future<EditDocumentVersion?> show(BuildContext context) {
    return showDialog<EditDocumentVersion>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (BuildContext ctx) => EditVersionDialog(
        onContinue: (EditDocumentVersion v) => Navigator.of(ctx).pop(v),
      ),
    );
  }

  @override
  State<EditVersionDialog> createState() => _EditVersionDialogState();
}

class _EditVersionDialogState extends State<EditVersionDialog> {
  EditDocumentVersion _selected = EditDocumentVersion.lastEdited;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Which version do you want to edit?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SheetOptionTile(
            label: 'Original document',
            subtitle: 'Start again from the first scan',
            isSelected: _selected == EditDocumentVersion.original,
            showChevron: false,
            onTap: () =>
                setState(() => _selected = EditDocumentVersion.original),
          ),
          SheetOptionTile(
            label: 'Last edited document',
            subtitle: 'Continue from your latest changes',
            isSelected: _selected == EditDocumentVersion.lastEdited,
            showChevron: false,
            onTap: () =>
                setState(() => _selected = EditDocumentVersion.lastEdited),
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextActionButton(
          label: 'Continue',
          onPressed: () => widget.onContinue(_selected),
        ),
      ],
    );
  }
}
