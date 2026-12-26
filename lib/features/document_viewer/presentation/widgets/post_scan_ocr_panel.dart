import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';

/// Bottom OCR preview card with extracted text and export action chips.
class PostScanOcrPanel extends StatelessWidget {
  const PostScanOcrPanel({
    super.key,
    required this.extractedText,
    required this.onClose,
    required this.onCopyAll,
    required this.onExportTxt,
    required this.onTranslate,
    required this.onSearch,
  });

  final String extractedText;
  final VoidCallback onClose;
  final VoidCallback onCopyAll;
  final VoidCallback onExportTxt;
  final VoidCallback onTranslate;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return ToolDock(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Extracted Text Preview',
                      style: AppTypography.headlineSm.copyWith(
                        color: onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '84 words • 98% accuracy',
                      style: AppTypography.bodySm.copyWith(color: muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconCircleButton(
                icon: const Icon(Symbols.close_rounded, size: 18),
                size: 32,
                backgroundColor: docColors.surfaceSubdued,
                tooltip: 'Close',
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: docColors.surfaceSubdued,
              borderRadius: AppRadii.roundedInput,
            ),
            constraints: const BoxConstraints(maxHeight: 110),
            child: SingleChildScrollView(
              child: Text(
                extractedText,
                style: AppTypography.bodySm.copyWith(
                  height: 1.4,
                  color: onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _PanelChip(
                icon: Symbols.content_copy_rounded,
                label: 'Copy All',
                isPrimary: true,
                onTap: onCopyAll,
              ),
              const SizedBox(width: 8),
              _PanelChip(
                icon: Symbols.description_rounded,
                label: 'TXT',
                onTap: onExportTxt,
              ),
              const SizedBox(width: 8),
              _PanelChip(
                icon: Symbols.translate_rounded,
                label: 'Translate',
                onTap: onTranslate,
              ),
              const SizedBox(width: 8),
              _PanelChip(
                icon: Symbols.search_rounded,
                label: 'Search',
                onTap: onSearch,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelChip extends StatelessWidget {
  const _PanelChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Expanded(
      child: Material(
        color: isPrimary ? docColors.accentButton : docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedPill,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.roundedPill,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 16,
                  color: isPrimary ? docColors.onAccent : onSurface,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTypography.labelSm.copyWith(
                        color: isPrimary ? docColors.onAccent : onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
