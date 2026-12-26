import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';

/// Floating bottom action bar displayed when multi-selection mode is active in Trash.
class TrashSelectionBottomBar extends StatelessWidget {
  const TrashSelectionBottomBar({
    super.key,
    required this.selectedCount,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final int selectedCount;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final bool hasSelection = selectedCount > 0;
    return SafeArea(
      top: false,
      child: ToolDock(
        child: Row(
          children: <Widget>[
            Expanded(
              child: DockTool(
                icon: Symbols.restore_from_trash_rounded,
                label: 'Restore',
                onTap: hasSelection ? onRestore : null,
              ),
            ),
            Expanded(
              child: DockTool(
                icon: Symbols.delete_forever_rounded,
                label: 'Delete forever',
                isDestructive: true,
                onTap: hasSelection ? onDeleteForever : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
