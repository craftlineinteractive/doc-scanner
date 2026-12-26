import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/viewer_tool_tier.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';

/// Main 6-tool bottom bar for Saved Document Viewer matching Frame 1.
class SavedViewerMainToolbar extends StatelessWidget {
  const SavedViewerMainToolbar({
    super.key,
    required this.currentTier,
    required this.onEditTap,
    required this.onEditAllTap,
    required this.onOpenPdfTap,
    required this.onShareTap,
    required this.onSaveTap,
    required this.onRetakeTap,
  });

  final ViewerToolTier currentTier;
  final VoidCallback onEditTap;
  final VoidCallback onEditAllTap;
  final VoidCallback onOpenPdfTap;
  final VoidCallback onShareTap;
  final VoidCallback onSaveTap;
  final VoidCallback onRetakeTap;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: ToolDockRow(
        children: <Widget>[
          DockTool(
            icon: Symbols.edit_rounded,
            label: 'Edit',
            isActive:
                currentTier == ViewerToolTier.edit ||
                currentTier == ViewerToolTier.crop,
            onTap: onEditTap,
          ),
          DockTool(
            icon: Symbols.edit_document_rounded,
            label: 'Edit All',
            onTap: onEditAllTap,
          ),
          DockTool(
            icon: Symbols.picture_as_pdf_rounded,
            label: 'Open PDF',
            isActive: currentTier == ViewerToolTier.pdf,
            onTap: onOpenPdfTap,
          ),
          DockTool(
            icon: Symbols.share_rounded,
            label: 'Share',
            onTap: onShareTap,
          ),
          DockTool(
            icon: Symbols.download_rounded,
            label: 'Save',
            onTap: onSaveTap,
          ),
          DockTool(
            icon: Symbols.photo_camera_rounded,
            label: 'Retake',
            onTap: onRetakeTap,
          ),
        ],
      ),
    );
  }
}

/// PDF sub-tool row for Saved Document Viewer Frame 5.
class SavedViewerPdfSubToolbar extends StatelessWidget {
  const SavedViewerPdfSubToolbar({
    super.key,
    required this.onCompress,
    required this.onWatermark,
    required this.onFitType,
    required this.onPageSize,
    required this.onOrientation,
    required this.onMore,
  });

  final VoidCallback onCompress;
  final VoidCallback onWatermark;
  final VoidCallback onFitType;
  final VoidCallback onPageSize;
  final VoidCallback onOrientation;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      child: ToolDockRow(
        children: <Widget>[
          DockTool(
            icon: Symbols.compress_rounded,
            label: 'Compress',
            onTap: onCompress,
          ),
          DockTool(
            icon: Symbols.branding_watermark_rounded,
            label: 'Watermark',
            onTap: onWatermark,
          ),
          DockTool(
            icon: Symbols.fit_screen_rounded,
            label: 'Fit Type',
            onTap: onFitType,
          ),
          DockTool(
            icon: Symbols.aspect_ratio_rounded,
            label: 'Page Size',
            onTap: onPageSize,
          ),
          DockTool(
            icon: Symbols.screen_rotation_rounded,
            label: 'Orientation',
            onTap: onOrientation,
          ),
          DockTool(
            icon: Symbols.more_horiz_rounded,
            label: 'More',
            onTap: onMore,
          ),
        ],
      ),
    );
  }
}
