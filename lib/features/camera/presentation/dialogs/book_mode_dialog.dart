import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../application/book_scan_type.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';

/// Modal dialog allowing the user to configure Book scanning mode.
class BookModeDialog extends StatelessWidget {
  const BookModeDialog({
    super.key,
    required this.currentType,
    required this.onSelected,
  });

  final BookScanType currentType;
  final ValueChanged<BookScanType> onSelected;

  static Future<BookScanType?> show(
    BuildContext context, {
    required BookScanType currentType,
    required ValueChanged<BookScanType> onSelected,
  }) {
    return showDialog<BookScanType>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) =>
          BookModeDialog(currentType: currentType, onSelected: onSelected),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Scan Book',
      onClose: () => Navigator.of(context).pop(),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final BookScanType type in BookScanType.values)
            SheetOptionTile(
              icon: _iconFor(type),
              label: type.title,
              subtitle: type.subtitle,
              isSelected: type == currentType,
              onTap: () {
                onSelected(type);
                Navigator.of(context).pop(type);
              },
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(BookScanType type) => switch (type) {
    BookScanType.singlePage => Symbols.menu_book_rounded,
    BookScanType.twoPages => Symbols.auto_stories_rounded,
    BookScanType.flattenCurved => Symbols.crop_free_rounded,
  };
}
