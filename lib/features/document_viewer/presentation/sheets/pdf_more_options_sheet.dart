import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';

/// More PDF options bottom sheet matching Frame 5 of Saved Document Viewer suite.
class PdfMoreOptionsSheet extends StatelessWidget {
  const PdfMoreOptionsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => const PdfMoreOptionsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'More PDF options',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetOptionTile(
              icon: Symbols.view_headline_rounded,
              label: 'Header and footer',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'Custom header and footer configured',
                );
              },
            ),
            SheetOptionTile(
              icon: Symbols.open_in_new_rounded,
              label: 'Open with...',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'Simulating open with default PDF viewer',
                );
              },
            ),
            SheetOptionTile(
              icon: Symbols.format_color_fill_rounded,
              label: 'PDF background color',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'Background color set to Pure White',
                );
              },
            ),
            SheetOptionTile(
              icon: Symbols.photo_size_select_small_rounded,
              label: 'Resize',
              onTap: () {
                Navigator.of(context).pop();
                showAppSnackbar(
                  context: context,
                  message: 'PDF pages resized to A4 Standard',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
