import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/trash_item.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';

/// Bottom sheet presenting quick actions for a single trash item.
class TrashItemOptionsSheet extends StatelessWidget {
  const TrashItemOptionsSheet({
    super.key,
    required this.item,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final TrashItem item;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  static Future<void> show(
    BuildContext context, {
    required TrashItem item,
    required VoidCallback onRestore,
    required VoidCallback onDeleteForever,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => TrashItemOptionsSheet(
        item: item,
        onRestore: onRestore,
        onDeleteForever: onDeleteForever,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Item options',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetOptionTile(
              icon: Symbols.restore_from_trash_rounded,
              label: 'Restore',
              showChevron: false,
              onTap: () {
                Navigator.of(context).pop();
                onRestore();
              },
            ),
            SheetOptionTile(
              icon: Symbols.delete_forever_rounded,
              label: 'Delete forever',
              isDestructive: true,
              onTap: () {
                Navigator.of(context).pop();
                onDeleteForever();
              },
            ),
          ],
        ),
      ),
    );
  }
}
