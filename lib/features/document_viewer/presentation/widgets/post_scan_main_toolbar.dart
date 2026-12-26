import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';

/// 9-tool horizontal scroll bottom bar for Post-Scan Viewer.
class PostScanMainToolbar extends StatelessWidget {
  const PostScanMainToolbar({
    super.key,
    required this.isEditActive,
    required this.onEditTap,
    required this.onOpenPdfTap,
    required this.onShareTap,
    required this.onRetakeTap,
    required this.onPrintTap,
    required this.onCopyTextTap,
    required this.onImageToTap,
    required this.onRotateTap,
    required this.onMoreTap,
  });

  final bool isEditActive;
  final VoidCallback onEditTap;
  final VoidCallback onOpenPdfTap;
  final VoidCallback onShareTap;
  final VoidCallback onRetakeTap;
  final VoidCallback onPrintTap;
  final VoidCallback onCopyTextTap;
  final VoidCallback onImageToTap;
  final VoidCallback onRotateTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: ToolDockRow(
        children: <Widget>[
          DockTool(
            icon: Symbols.edit_rounded,
            label: 'Edit',
            isActive: isEditActive,
            onTap: onEditTap,
          ),
          DockTool(
            icon: Symbols.picture_as_pdf_rounded,
            label: 'Open PDF',
            onTap: onOpenPdfTap,
          ),
          DockTool(
            icon: Symbols.share_rounded,
            label: 'Share',
            onTap: onShareTap,
          ),
          DockTool(
            icon: Symbols.photo_camera_rounded,
            label: 'Retake',
            onTap: onRetakeTap,
          ),
          DockTool(
            icon: Symbols.print_rounded,
            label: 'Print',
            onTap: onPrintTap,
          ),
          DockTool(
            icon: Symbols.document_scanner_rounded,
            label: 'Copy Text',
            onTap: onCopyTextTap,
          ),
          DockTool(
            icon: Symbols.image_rounded,
            label: 'Image To',
            onTap: onImageToTap,
          ),
          DockTool(
            icon: Symbols.rotate_right_rounded,
            label: 'Rotate',
            onTap: onRotateTap,
          ),
          DockTool(
            icon: Symbols.more_horiz_rounded,
            label: 'More',
            onTap: onMoreTap,
          ),
        ],
      ),
    );
  }
}
