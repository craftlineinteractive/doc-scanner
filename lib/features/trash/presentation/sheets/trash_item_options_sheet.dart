import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../domain/trash_item.dart';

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
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Material(
      color: surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'ITEM OPTIONS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: muted,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Divider(height: 1, color: docColors.hairline),
            ListTile(
              leading: Icon(
                Symbols.restore_from_trash_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 22,
              ),
              title: Text(
                'Restore',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: onSurface,
                ),
              ),
              onTap: () {
                Navigator.of(context).pop();
                onRestore();
              },
            ),
            Divider(height: 1, color: docColors.hairline),
            ListTile(
              leading: Icon(
                Symbols.delete_forever_rounded,
                color: docColors.destructive,
                size: 22,
              ),
              title: Text(
                'Delete forever',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: docColors.destructiveText,
                ),
              ),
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
