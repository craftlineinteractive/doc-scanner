import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../domain/language_rules.dart';
import '../../domain/ocr_language.dart';

/// Shared row rendering an OCR language across picker and manager views.
class LanguageRowTile extends StatelessWidget {
  const LanguageRowTile({
    super.key,
    required this.language,
    required this.isDefault,
    required this.isPickerMode,
    this.onSelect,
    this.onDownload,
    this.onCancelDownload,
    this.onRetry,
    this.onUpdate,
    this.onDelete,
  });

  final OcrLanguage language;
  final bool isDefault;
  final bool isPickerMode;
  final VoidCallback? onSelect;
  final VoidCallback? onDownload;
  final VoidCallback? onCancelDownload;
  final VoidCallback? onRetry;
  final VoidCallback? onUpdate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final bool downloaded = LanguageRules.isDownloaded(language);
    final bool canTapRow = downloaded && onSelect != null;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color primary = Theme.of(context).colorScheme.primary;
    final DocColors docColors = context.docColors;

    return Semantics(
      selected: isDefault,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: InkWell(
          onTap: canTapRow ? onSelect : null,
          borderRadius: AppRadii.roundedInput,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  textDirection: TextDirection.ltr,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            language.nativeName,
                            style: AppTypography.headlineSm.copyWith(
                              color: onSurface,
                              height: 1.35,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            language.englishName,
                            style: AppTypography.bodySm.copyWith(color: muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.48,
                      ),
                      child: _buildTrailing(context, primary, docColors),
                    ),
                  ],
                ),
                if (language.status == LanguageStatus.downloading &&
                    !isPickerMode)
                  _ManagerDownloadBar(language: language),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrailing(
    BuildContext context,
    Color primary,
    DocColors docColors,
  ) {
    final int percent = (language.downloadProgress * 100).round().clamp(0, 100);

    if (isPickerMode) {
      switch (language.status) {
        case LanguageStatus.downloaded:
        case LanguageStatus.updateAvailable:
          return isDefault
              ? Icon(Symbols.check_rounded, color: primary, size: 22)
              : const SizedBox(width: 22);
        case LanguageStatus.downloading:
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Semantics(
                label: '${language.englishName}, downloading, $percent percent',
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    value: language.downloadProgress,
                    strokeWidth: 2.5,
                    color: primary,
                  ),
                ),
              ),
              if (onCancelDownload != null)
                IconCircleButton(
                  icon: const Icon(Symbols.close_rounded, size: 18),
                  tooltip: 'Cancel ${language.englishName} download',
                  onPressed: onCancelDownload,
                ),
            ],
          );
        case LanguageStatus.notDownloaded:
        case LanguageStatus.failed:
          return _ActionPillButton(
            label: 'Download · ${language.sizeMb} MB',
            onPressed: onDownload,
          );
      }
    }

    // Manager mode
    switch (language.status) {
      case LanguageStatus.downloaded:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Symbols.check_circle_rounded,
              color: docColors.success,
              size: 20,
            ),
            if (isDefault) ...<Widget>[
              const SizedBox(width: AppSpacing.xs),
              const StatusChip(
                label: 'Default',
                variant: StatusChipVariant.primary,
              ),
            ],
            if (!language.isBundled)
              IconCircleButton(
                icon: Icon(
                  Symbols.delete_outline_rounded,
                  size: 20,
                  color: isDefault
                      ? Theme.of(
                          context,
                        ).colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
                      : docColors.destructive,
                ),
                tooltip: isDefault
                    ? 'Choose another default language first'
                    : 'Delete ${language.englishName}',
                onPressed: isDefault ? null : onDelete,
              ),
          ],
        );
      case LanguageStatus.updateAvailable:
        return Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            const StatusChip(
              label: 'Update',
              variant: StatusChipVariant.warning,
            ),
            _ActionPillButton(
              label: 'Update · ${language.sizeMb} MB',
              onPressed: onUpdate,
            ),
          ],
        );
      case LanguageStatus.notDownloaded:
        return _ActionPillButton(
          label: 'Download · ${language.sizeMb} MB',
          onPressed: onDownload,
        );
      case LanguageStatus.downloading:
        return IconCircleButton(
          icon: const Icon(Symbols.close_rounded, size: 20),
          tooltip: 'Cancel ${language.englishName} download',
          onPressed: onCancelDownload,
        );
      case LanguageStatus.failed:
        return Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              'Download failed',
              style: AppTypography.labelSm.copyWith(
                color: docColors.destructiveText,
              ),
            ),
            _ActionPillButton(label: 'Retry', onPressed: onRetry),
          ],
        );
    }
  }
}

class _ManagerDownloadBar extends StatelessWidget {
  const _ManagerDownloadBar({required this.language});

  final OcrLanguage language;

  @override
  Widget build(BuildContext context) {
    final int percent = (language.downloadProgress * 100).round().clamp(0, 100);
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final DocColors docColors = context.docColors;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(
        label: '${language.englishName}, downloading, $percent percent',
        child: Row(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadii.roundedPill,
                child: LinearProgressIndicator(
                  value: language.downloadProgress,
                  minHeight: 6,
                  backgroundColor: docColors.primaryTint,
                  color: primary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$percent%',
              style: AppTypography.labelSm.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;
    final DocColors docColors = context.docColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          side: BorderSide(color: docColors.hairline),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.roundedPill,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelMd.copyWith(color: primary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
