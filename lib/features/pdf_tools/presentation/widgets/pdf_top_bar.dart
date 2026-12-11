import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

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
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Container(
        color: surface,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Symbols.arrow_back_rounded),
                    color: onSurface,
                    onPressed: onBack,
                    tooltip: 'Back',
                  ),
                  Expanded(
                    child: Text(
                      fileName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Symbols.search_rounded),
                    color: onSurface,
                    onPressed: onSearchTap,
                    tooltip: 'Search document',
                  ),
                  IconButton(
                    icon: const Icon(Symbols.help_outline_rounded),
                    color: onSurface,
                    onPressed: onHelpTap,
                    tooltip: 'Toolkit Help',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
