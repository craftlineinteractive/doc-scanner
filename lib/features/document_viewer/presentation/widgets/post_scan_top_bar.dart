import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';

/// Top bar for Post-Scan Viewer supporting normal, crop, and OCR modes.
class PostScanTopBar extends StatelessWidget implements PreferredSizeWidget {
  const PostScanTopBar({
    super.key,
    required this.title,
    required this.currentPage,
    required this.totalPages,
    required this.isCropMode,
    required this.isOcrActive,
    required this.isFavorite,
    required this.onBack,
    required this.onTitleTap,
    required this.onFavoriteToggle,
    required this.onMoreTap,
    required this.onCropApply,
    required this.onCropCancel,
  });

  final String title;
  final int currentPage;
  final int totalPages;
  final bool isCropMode;
  final bool isOcrActive;
  final bool isFavorite;
  final VoidCallback onBack;
  final VoidCallback onTitleTap;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onMoreTap;
  final VoidCallback onCropApply;
  final VoidCallback onCropCancel;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (isCropMode) {
      return AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Symbols.close_rounded, color: onSurface),
          onPressed: onCropCancel,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Crop & Perspective',
              style: TextStyle(
                color: onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            Row(
              children: <Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.cameraDetection,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Auto Edge Detection ON',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            icon: Icon(
              Symbols.check_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: onCropApply,
          ),
        ],
      );
    }

    if (isOcrActive) {
      return AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Symbols.arrow_back_rounded,
            color: onSurface,
          ),
          onPressed: onBack,
        ),
        centerTitle: true,
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: docColors.successTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Symbols.verified_rounded,
                size: 16,
                color: docColors.successText,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'OCR Extracted • 98% accuracy',
                  style: TextStyle(
                    color: docColors.successText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'More options',
            icon: Icon(
              Symbols.more_vert_rounded,
              color: onSurface,
            ),
            onPressed: onMoreTap,
          ),
        ],
      );
    }

    return AppBar(
      backgroundColor: surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(
          Symbols.arrow_back_rounded,
          color: onSurface,
        ),
        onPressed: onBack,
      ),
      titleSpacing: 0,
      title: InkWell(
        onTap: onTitleTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Symbols.edit_rounded,
                size: 14,
                color: muted,
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: docColors.surfaceSubdued,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$currentPage / $totalPages',
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          icon: Icon(
            isFavorite ? Symbols.star_rounded : Symbols.star_outline_rounded,
            color: isFavorite ? docColors.gold : muted,
          ),
          onPressed: onFavoriteToggle,
        ),
        IconButton(
          tooltip: 'More options',
          icon: Icon(
            Symbols.more_vert_rounded,
            color: onSurface,
          ),
          onPressed: onMoreTap,
        ),
      ],
    );
  }
}
