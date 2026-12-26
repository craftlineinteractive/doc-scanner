import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

/// App bar for the resting PDF viewer matching Frame 1.
class PdfTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PdfTopBar({
    super.key,
    required this.fileName,
    required this.onBack,
    required this.onSearchTap,
    required this.onHelpTap,
  });

  final String fileName;
  final VoidCallback onBack;
  final VoidCallback onSearchTap;
  final VoidCallback onHelpTap;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return BackTitleBar(
      title: fileName,
      onBack: onBack,
      actions: <Widget>[
        IconCircleButton(
          icon: const Icon(Symbols.search_rounded),
          onPressed: onSearchTap,
          tooltip: 'Search document',
        ),
        IconCircleButton(
          icon: const Icon(Symbols.help_rounded),
          onPressed: onHelpTap,
          tooltip: 'Toolkit Help',
        ),
      ],
    );
  }
}
