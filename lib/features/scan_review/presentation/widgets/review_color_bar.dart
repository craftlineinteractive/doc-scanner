import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/widgets/chips/filter_preset_thumb.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/scan_filter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/navigation/tool_dock.dart';

/// Secondary action toolbar displayed when Color sub-mode is active in Scan Review.
class ReviewColorBar extends StatelessWidget {
  const ReviewColorBar({
    super.key,
    required this.selectedFilter,
    required this.applyToAll,
    required this.onSelectFilter,
    required this.onToggleApplyToAll,
  });

  final ScanFilter selectedFilter;
  final bool applyToAll;
  final ValueChanged<ScanFilter> onSelectFilter;
  final VoidCallback onToggleApplyToAll;

  @override
  Widget build(BuildContext context) {
    return ToolDock(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Horizontal preset strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ScanFilter.values.map((filter) {
                final bool isSelected = filter == selectedFilter;
                Widget? previewWidget;

                final matrix = filter.colorFilter;
                if (matrix != null) {
                  previewWidget = ColorFiltered(
                    colorFilter: matrix,
                    child: const MockDocumentPage(
                      variant: MockDocumentVariant.receipt,
                      showBorder: false,
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: FilterPresetThumb(
                    name: filter.label,
                    isSelected: isSelected,
                    preview: previewWidget,
                    onTap: () => onSelectFilter(filter),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Apply to all pages row
          InkWell(
            onTap: onToggleApplyToAll,
            borderRadius: AppRadii.roundedMd,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: applyToAll
                          ? context.docColors.accentButton
                          : context.docColors.switchOff,
                    ),
                    alignment: Alignment.center,
                    child: applyToAll
                        ? Icon(
                            Symbols.check_rounded,
                            size: 16,
                            color: context.docColors.onAccent,
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Apply to all pages',
                      style: AppTypography.rowTitle.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
