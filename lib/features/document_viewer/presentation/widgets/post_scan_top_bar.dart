import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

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
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (isCropMode) {
      return BackTitleBar(
        title: 'Crop & Perspective',
        leading: IconCircleButton(
          icon: const Icon(Symbols.close_rounded),
          tooltip: 'Cancel crop',
          onPressed: onCropCancel,
        ),
        titleWidget: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Crop & Perspective',
                style: AppTypography.headlineSm.copyWith(color: onSurface),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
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
                  Text(
                    'Auto Edge Detection ON',
                    style: AppTypography.bodySm.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: <Widget>[
          IconCircleButton(
            icon: const Icon(Symbols.check_rounded),
            iconColor: docColors.onAccent,
            backgroundColor: docColors.accentButton,
            tooltip: 'Apply crop',
            onPressed: onCropApply,
          ),
        ],
      );
    }

    final Widget more = IconCircleButton(
      icon: const Icon(Symbols.more_vert_rounded),
      tooltip: 'More options',
      onPressed: onMoreTap,
    );

    if (isOcrActive) {
      return BackTitleBar(
        title: title,
        onBack: onBack,
        titleWidget: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: docColors.successTint,
            borderRadius: AppRadii.roundedPill,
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
                  style: AppTypography.labelSm.copyWith(
                    color: docColors.successText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[more],
      );
    }

    return BackTitleBar(
      title: title,
      onBack: onBack,
      titleWidget: InkWell(
        onTap: onTitleTap,
        borderRadius: AppRadii.roundedMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  title,
                  style: AppTypography.headlineSm.copyWith(color: onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Symbols.edit_rounded, size: 14, color: muted),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: AppRadii.roundedPill,
          ),
          child: Text(
            '$currentPage / $totalPages',
            style: AppTypography.labelSm.copyWith(color: muted),
          ),
        ),
        IconCircleButton(
          icon: Icon(Symbols.star_rounded, fill: isFavorite ? 1 : 0),
          iconColor: isFavorite ? docColors.gold : muted,
          tooltip: isFavorite ? 'Remove from favourites' : 'Add to favourites',
          onPressed: onFavoriteToggle,
        ),
        more,
      ],
    );
  }
}
