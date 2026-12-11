import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/theme_presets.dart';

/// Selectable accent preset card showing a miniature Home screen preview.
class ThemePresetCard extends StatelessWidget {
  const ThemePresetCard({
    super.key,
    required this.preset,
    required this.isSelected,
    required this.isActive,
    required this.previewDark,
    required this.previewAmoled,
    required this.onTap,
  });

  final AccentPreset preset;
  final bool isSelected;
  final bool isActive;
  final bool previewDark;
  final bool previewAmoled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color surface = Theme.of(context).cardTheme.color ?? AppColors.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final bool isDarkApp = Theme.of(context).brightness == Brightness.dark;

    final String statusText = isActive
        ? ', currently active'
        : (isSelected ? ', selected' : '');
    final String proText = preset.isPremium ? ', Pro theme' : ', Free theme';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${preset.name}$proText$statusText',
      child: Material(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.roundedCard,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: AppRadii.roundedCard,
              border: Border.all(
                color: isSelected ? primary : docColors.hairline,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isDarkApp ? null : AppShadows.level1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _MiniHomePreview(
                    preset: preset,
                    previewDark: previewDark,
                    previewAmoled: previewAmoled,
                    isSelected: isSelected,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: previewDark
                            ? preset.primaryDark
                            : preset.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        preset.name,
                        style: AppTypography.labelMd.copyWith(
                          color: onSurface,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (preset.isPremium) ...<Widget>[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: docColors.goldTint,
                          borderRadius: AppRadii.roundedPill,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Symbols.workspace_premium_rounded,
                              size: 12,
                              color: docColors.gold,
                              fill: 1.0,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              'PRO',
                              style: AppTypography.labelSm.copyWith(
                                color: isDarkApp
                                    ? docColors.gold
                                    : AppColors.goldDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniHomePreview extends StatelessWidget {
  const _MiniHomePreview({
    required this.preset,
    required this.previewDark,
    required this.previewAmoled,
    required this.isSelected,
  });

  final AccentPreset preset;
  final bool previewDark;
  final bool previewAmoled;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final Color canvas = !previewDark
        ? AppColors.canvas
        : (previewAmoled ? AppColors.amoledCanvas : AppColors.darkCanvas);
    final Color card = !previewDark
        ? AppColors.surface
        : (previewAmoled ? AppColors.amoledSurface : AppColors.darkSurface);
    final Color hairline = !previewDark
        ? AppColors.hairline
        : (previewAmoled ? AppColors.amoledHairline : AppColors.darkHairline);
    final Color accentFg = previewDark ? preset.primaryDark : preset.primary;
    final Color tint = previewDark ? preset.tintDark : preset.primaryTint;
    final Color textBar = previewDark
        ? AppColors.darkTextPrimary.withValues(alpha: 0.72)
        : AppColors.textPrimary.withValues(alpha: 0.68);
    final Color mutedBar = previewDark
        ? AppColors.darkTextMuted.withValues(alpha: 0.45)
        : AppColors.textMuted.withValues(alpha: 0.4);

    return ClipRRect(
      borderRadius: AppRadii.roundedMd,
      child: Container(
        decoration: BoxDecoration(
          color: canvas,
          borderRadius: AppRadii.roundedMd,
          border: Border.all(color: hairline),
        ),
        child: Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Mini top bar
                  Row(
                    children: <Widget>[
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Symbols.menu_rounded,
                          size: 10,
                          color: accentFg,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: textBar,
                            borderRadius: AppRadii.roundedPill,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Mini search bar
                  Container(
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: AppRadii.roundedPill,
                      border: Border.all(color: hairline),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Symbols.search_rounded, size: 9, color: accentFg),
                        const SizedBox(width: 4),
                        Container(
                          width: 34,
                          height: 4,
                          decoration: BoxDecoration(
                            color: mutedBar,
                            borderRadius: AppRadii.roundedPill,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Mini document card 1
                  _MiniDocRow(
                    card: card,
                    hairline: hairline,
                    tint: tint,
                    accentFg: accentFg,
                    textBar: textBar,
                    mutedBar: mutedBar,
                  ),
                  const SizedBox(height: 4),
                  // Mini document card 2
                  _MiniDocRow(
                    card: card,
                    hairline: hairline,
                    tint: tint,
                    accentFg: accentFg,
                    textBar: textBar,
                    mutedBar: mutedBar,
                  ),
                ],
              ),
            ),
            // Mini dual pill FAB
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: preset.primary,
                  borderRadius: AppRadii.roundedPill,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Symbols.photo_camera_rounded,
                      size: 11,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Icon(Symbols.add_rounded, size: 11, color: Colors.white),
                  ],
                ),
              ),
            ),
            // Selected check badge
            if (isSelected)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: preset.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Symbols.check_rounded,
                    size: 13,
                    color: Colors.white,
                    weight: 700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniDocRow extends StatelessWidget {
  const _MiniDocRow({
    required this.card,
    required this.hairline,
    required this.tint,
    required this.accentFg,
    required this.textBar,
    required this.mutedBar,
  });

  final Color card;
  final Color hairline;
  final Color tint;
  final Color accentFg;
  final Color textBar;
  final Color mutedBar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: hairline),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 14,
            height: 18,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Icon(Symbols.description_rounded, size: 9, color: accentFg),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 4,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: textBar,
                    borderRadius: AppRadii.roundedPill,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  height: 3,
                  width: 32,
                  decoration: BoxDecoration(
                    color: mutedBar,
                    borderRadius: AppRadii.roundedPill,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
