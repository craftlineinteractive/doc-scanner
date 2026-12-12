import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../domain/split_plan.dart';

/// Mode-specific input controls for [SplitPdfScreen].
class SplitModeControls extends StatelessWidget {
  const SplitModeControls({
    super.key,
    required this.mode,
    required this.pageCount,
    required this.rangesController,
    required this.everyN,
    required this.selectedPages,
    required this.plan,
    required this.onRangesChanged,
    required this.onEveryNChanged,
    required this.onTogglePage,
    required this.onSelectAllPages,
    required this.onClearPages,
  });

  final SplitMode mode;
  final int pageCount;
  final TextEditingController rangesController;
  final int everyN;
  final Set<int> selectedPages;
  final SplitPlanResult plan;
  final ValueChanged<String> onRangesChanged;
  final ValueChanged<int> onEveryNChanged;
  final ValueChanged<int> onTogglePage;
  final VoidCallback onSelectAllPages;
  final VoidCallback onClearPages;

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case SplitMode.ranges:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppTextField(
              controller: rangesController,
              label: 'Page ranges',
              hintText: 'e.g. 1-3, 5, 8-10',
              errorText: plan.error,
              onChanged: onRangesChanged,
            ),
            if (plan.isValid) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${plan.outputs.length} '
                '${plan.outputs.length == 1 ? 'file' : 'files'} will be created',
                style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        );

      case SplitMode.everyN:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Pages per file',
              style: AppTypography.labelMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Decrease pages per file',
                  onPressed: everyN > 1 ? () => onEveryNChanged(everyN - 1) : null,
                  icon: const Icon(Symbols.remove_circle_outline_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Text(
                    '$everyN',
                    style: AppTypography.headlineMd.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Increase pages per file',
                  onPressed: everyN < pageCount - 1
                      ? () => onEveryNChanged(everyN + 1)
                      : null,
                  icon: const Icon(Symbols.add_circle_outline_rounded),
                ),
                const Spacer(),
                if (plan.isValid)
                  Text(
                    '${plan.outputs.length} files',
                    style: AppTypography.labelMd.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ],
        );

      case SplitMode.singlePages:
        return Text(
          plan.error ?? '$pageCount files will be created',
          style: AppTypography.bodyMd.copyWith(
            color: plan.error != null
                ? context.docColors.destructiveText
                : AppColors.textMuted,
          ),
        );

      case SplitMode.extractSelected:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${selectedPages.length} '
                    '${selectedPages.length == 1 ? 'page' : 'pages'} selected',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextActionButton(label: 'Select all', onPressed: onSelectAllPages),
                TextActionButton(label: 'Clear', onPressed: onClearPages),
              ],
            ),
            Text(
              'One file will be created',
              style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: AppSpacing.xs,
                crossAxisSpacing: AppSpacing.xs,
                childAspectRatio: 2.0,
              ),
              itemCount: pageCount,
              itemBuilder: (BuildContext context, int index) {
                final int pageNum = index + 1;
                final bool selected = selectedPages.contains(pageNum);
                final Color primary = Theme.of(context).colorScheme.primary;
                final DocColors docColors = context.docColors;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: 'Page $pageNum',
                  child: InkWell(
                    onTap: () => onTogglePage(pageNum),
                    borderRadius: AppRadii.roundedInput,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? docColors.primaryTint
                            : Theme.of(context).cardTheme.color,
                        borderRadius: AppRadii.roundedInput,
                        border: Border.all(
                          color: selected ? primary : docColors.hairline,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        'Page $pageNum',
                        style: AppTypography.labelMd.copyWith(
                          color: selected
                              ? primary
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
    }
  }
}
