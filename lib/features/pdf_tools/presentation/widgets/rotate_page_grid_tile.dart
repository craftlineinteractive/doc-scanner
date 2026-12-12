import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/page_edit_state.dart';

/// Selectable 3-column page thumbnail tile supporting rotation and soft-delete.
class RotatePageGridTile extends StatelessWidget {
  const RotatePageGridTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onRestore,
  });

  final PageEditItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final int pageNum = item.originalIndex + 1;
    final MockDocumentVariant variant =
        MockDocumentVariant.values[item.originalIndex %
            MockDocumentVariant.values.length];

    return Semantics(
      button: true,
      selected: selected,
      label: item.deleted
          ? 'Page $pageNum, deleted'
          : 'Page $pageNum, rotated ${item.quarterTurns * 90} degrees',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedCard,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: AppRadii.roundedCard,
            border: Border.all(
              color: selected
                  ? primary
                  : (item.deleted ? docColors.destructive : docColors.hairline),
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Opacity(
                opacity: item.deleted ? 0.35 : 1.0,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: item.quarterTurns,
                      child: MockDocumentPage(variant: variant),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: AppRadii.roundedPill,
                  ),
                  child: Text(
                    '$pageNum',
                    style: AppTypography.labelSm.copyWith(color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? primary : Colors.black38,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: selected
                      ? const Icon(
                          Symbols.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
              ),
              if (item.deleted)
                Center(
                  child: TextButton.icon(
                    onPressed: onRestore,
                    style: TextButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      foregroundColor: primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    icon: const Icon(Symbols.restore_from_trash_rounded, size: 16),
                    label: Text(
                      'Restore',
                      style: AppTypography.labelSm.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else if (item.quarterTurns != 0)
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: docColors.primaryTint,
                      borderRadius: AppRadii.roundedPill,
                    ),
                    child: Text(
                      '${item.quarterTurns * 90}°',
                      style: AppTypography.labelSm.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (!item.deleted && selected)
                Positioned(
                  bottom: 6,
                  left: 6,
                  child: Icon(
                    Symbols.check_circle_rounded,
                    size: 16,
                    color: AppColors.primary.withValues(alpha: 0.0),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
