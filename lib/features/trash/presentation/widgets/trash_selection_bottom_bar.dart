import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';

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
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: docColors.hairline)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.06),
            offset: Offset(0, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              Expanded(
                child: InkWell(
                  onTap: hasSelection ? onRestore : null,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Symbols.restore_from_trash_rounded,
                          color: hasSelection
                              ? Theme.of(context).colorScheme.primary
                              : muted.withValues(alpha: 0.5),
                          size: 20,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Restore',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hasSelection
                                ? Theme.of(context).colorScheme.primary
                                : muted.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(width: 1, height: 32, color: docColors.hairline),
              Expanded(
                child: InkWell(
                  onTap: hasSelection ? onDeleteForever : null,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Symbols.delete_forever_rounded,
                          color: hasSelection
                              ? docColors.destructive
                              : muted.withValues(alpha: 0.5),
                          size: 20,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Delete forever',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hasSelection
                                ? docColors.destructiveText
                                : muted.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
