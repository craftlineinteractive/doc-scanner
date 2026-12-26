import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';

/// 68px persistent bottom dock for PDF actions matching Frame 1.
class PdfBottomDock extends StatelessWidget {
  const PdfBottomDock({
    super.key,
    required this.onToolkitTap,
    required this.onToolTap,
  });

  final VoidCallback onToolkitTap;
  final ValueChanged<String> onToolTap;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: ToolDockRow(
        children: <Widget>[
          // 1. PDF Toolkit (highlighted)
          Semantics(
            label: 'PDF Toolkit',
            child: DockTool(
              icon: Symbols.home_repair_service_rounded,
              label: 'Toolkit',
              isActive: true,
              onTap: onToolkitTap,
            ),
          ),
          const SizedBox(width: 6),

          // 2. Share
          DockTool(
            icon: Symbols.share_rounded,
            label: 'Share',
            onTap: () => onToolTap('Share'),
          ),

          // 3. Save
          DockTool(
            icon: Symbols.download_rounded,
            label: 'Save',
            onTap: () => onToolTap('Save'),
          ),

          // 4. Watermark
          DockTool(
            icon: Symbols.verified_rounded,
            label: 'Watermark',
            onTap: () => onToolTap('Watermark'),
          ),

          // 5. Compress
          DockTool(
            icon: Symbols.compress_rounded,
            label: 'Compress',
            onTap: () => onToolTap('Compress'),
          ),

          // 6. Adjust
          DockTool(
            icon: Symbols.tune_rounded,
            label: 'Adjust',
            onTap: () => onToolTap('Adjust'),
          ),

          // 7. Edit
          DockTool(
            icon: Symbols.edit_rounded,
            label: 'Edit',
            onTap: () => onToolTap('Edit'),
          ),

          // 8. Open In
          DockTool(
            icon: Symbols.open_in_new_rounded,
            label: 'Open In',
            onTap: () => onToolTap('Open In'),
          ),

          // 9. Print
          DockTool(
            icon: Symbols.print_rounded,
            label: 'Print',
            onTap: () => onToolTap('Print'),
          ),
        ],
      ),
    );
  }
}
