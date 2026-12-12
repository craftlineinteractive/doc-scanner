import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../domain/pdf_source.dart';

/// Reorderable row for a selected PDF in [MergePdfScreen].
class MergeSourceRow extends StatelessWidget {
  const MergeSourceRow({
    super.key,
    required this.index,
    required this.source,
    required this.isLocked,
    required this.onUnlockTap,
    required this.onRemove,
  });

  final int index;
  final PdfSource source;
  final bool isLocked;
  final VoidCallback onUnlockTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Row(
        children: <Widget>[
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: 'Reorder ${source.name}',
              child: const SizedBox(
                width: 48,
                height: 56,
                child: Icon(
                  Symbols.drag_indicator_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: docColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${index + 1}',
              style: AppTypography.labelSm.copyWith(
                color: primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    source.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    source.summaryLabel,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isLocked)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: InkWell(
                onTap: onUnlockTap,
                borderRadius: AppRadii.roundedPill,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                  child: StatusChip(
                    label: 'Locked',
                    variant: StatusChipVariant.warning,
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Remove PDF',
            onPressed: onRemove,
            icon: const Icon(
              Symbols.close_rounded,
              size: 20,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
