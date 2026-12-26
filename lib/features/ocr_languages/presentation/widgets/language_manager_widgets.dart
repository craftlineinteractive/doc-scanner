import 'package:flutter/material.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/app_switch.dart';

/// Tabs in `OcrLanguageManagerScreen`.
enum OcrLanguageTab { downloaded, available }

/// Summary banner displaying total installed language count and disk footprint.
class LanguageSummaryBanner extends StatelessWidget {
  const LanguageSummaryBanner({
    super.key,
    required this.downloadedTotal,
    required this.usedMb,
  });

  final int downloadedTotal;
  final int usedMb;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: docColors.surfaceSubdued,
          borderRadius: AppRadii.roundedCard,
        ),
        child: Text(
          '$downloadedTotal languages downloaded • $usedMb MB',
          style: AppTypography.labelMd.copyWith(
            color: onSurface,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Accessible 48dp segmented control switching between Downloaded and Available packs.
class LanguageTabBar extends StatelessWidget {
  const LanguageTabBar({
    super.key,
    required this.selected,
    required this.downloadedCount,
    required this.availableCount,
    required this.onChanged,
  });

  final OcrLanguageTab selected;
  final int downloadedCount;
  final int availableCount;
  final ValueChanged<OcrLanguageTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      child: Container(
        decoration: BoxDecoration(
          color: docColors.surfaceSubdued,
          borderRadius: AppRadii.roundedPill,
        ),
        padding: const EdgeInsets.all(3),
        child: Row(
          children: <Widget>[
            _TabSegment(
              label: 'Downloaded ($downloadedCount)',
              isSelected: selected == OcrLanguageTab.downloaded,
              onTap: () => onChanged(OcrLanguageTab.downloaded),
            ),
            _TabSegment(
              label: 'Available ($availableCount)',
              isSelected: selected == OcrLanguageTab.available,
              onTap: () => onChanged(OcrLanguageTab.available),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabSegment extends StatelessWidget {
  const _TabSegment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color surface = theme.brightness == Brightness.dark
        ? context.docColors.switchOff
        : theme.cardTheme.color ?? Colors.white;
    final Color onSurface = theme.colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        child: Material(
          color: isSelected ? surface : Colors.transparent,
          borderRadius: AppRadii.roundedPill,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadii.roundedPill,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Text(
                    label,
                    style: AppTypography.labelMd.copyWith(
                      color: isSelected ? onSurface : muted,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sticky bottom card toggling Wi-Fi-only downloads and showing total language storage.
class LanguageWifiFooter extends StatelessWidget {
  const LanguageWifiFooter({
    super.key,
    required this.wifiOnly,
    required this.usedMb,
    required this.onChanged,
  });

  final bool wifiOnly;
  final int usedMb;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.sm,
        AppSpacing.screenMargin,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Download over Wi-Fi only',
                  style: AppTypography.bodyMd.copyWith(color: onSurface),
                ),
              ),
              PillSwitch(value: wifiOnly, onChanged: onChanged),
            ],
          ),
          Text(
            'Storage used by languages: $usedMb MB',
            style: AppTypography.bodySm.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
