import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/images_to_pdf_spec.dart';

/// Reorderable row for a selected image in [ImagesToPdfScreen].
class ImagesOrderRow extends StatelessWidget {
  const ImagesOrderRow({
    super.key,
    required this.index,
    required this.image,
    required this.onRemove,
  });

  final int index;
  final ImageItem image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final MockDocumentVariant variant =
        MockDocumentVariant.values[index % MockDocumentVariant.values.length];

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Row(
        children: <Widget>[
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: 'Reorder ${image.name}',
              child: const SizedBox(
                width: 48,
                height: 52,
                child: Icon(
                  Symbols.drag_indicator_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Container(
            width: 22,
            height: 22,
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
          SizedBox(
            width: 28,
            height: 36,
            child: MockDocumentPage(variant: variant),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              image.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Remove image',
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
