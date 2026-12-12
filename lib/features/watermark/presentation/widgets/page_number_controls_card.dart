import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../domain/page_number_spec.dart';

/// Card containing page numbering controls with live format previews.
class PageNumberControlsCard extends StatelessWidget {
  const PageNumberControlsCard({
    super.key,
    required this.spec,
    required this.startController,
    required this.startError,
    required this.onChanged,
  });

  final PageNumberSpec spec;
  final TextEditingController startController;
  final String? startError;
  final ValueChanged<PageNumberSpec> onChanged;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
        boxShadow: isDark ? null : AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Page numbers',
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          AppSwitch(
            title: 'Add page numbers',
            value: spec.enabled,
            onChanged: (bool val) => onChanged(spec.copyWith(enabled: val)),
          ),
          if (spec.enabled) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Format',
              style: AppTypography.labelMd.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<PageNumberFormat>(
              initialValue: spec.format,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                border: OutlineInputBorder(
                  borderRadius: AppRadii.roundedInput,
                  borderSide: BorderSide(color: docColors.hairline),
                ),
              ),
              items: <DropdownMenuItem<PageNumberFormat>>[
                for (final PageNumberFormat fmt in PageNumberFormat.values)
                  DropdownMenuItem<PageNumberFormat>(
                    value: fmt,
                    child: Text(fmt.example(3, 12)),
                  ),
              ],
              onChanged: (PageNumberFormat? val) {
                if (val != null) onChanged(spec.copyWith(format: val));
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Position',
              style: AppTypography.labelMd.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<PageNumberPosition>(
              initialValue: spec.position,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                border: OutlineInputBorder(
                  borderRadius: AppRadii.roundedInput,
                  borderSide: BorderSide(color: docColors.hairline),
                ),
              ),
              items: <DropdownMenuItem<PageNumberPosition>>[
                for (final PageNumberPosition pos in PageNumberPosition.values)
                  DropdownMenuItem<PageNumberPosition>(
                    value: pos,
                    child: Text(pos.label),
                  ),
              ],
              onChanged: (PageNumberPosition? val) {
                if (val != null) onChanged(spec.copyWith(position: val));
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: startController,
              label: 'Start from',
              hintText: '1',
              keyboardType: TextInputType.number,
              errorText: startError,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              onChanged: (String val) {
                final int? parsed = int.tryParse(val.trim());
                if (parsed != null && parsed >= 1 && parsed <= 999) {
                  onChanged(spec.copyWith(startNumber: parsed));
                } else {
                  onChanged(spec);
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSwitch(
              title: "Don't number the first page",
              value: spec.skipFirstPage,
              onChanged: (bool val) =>
                  onChanged(spec.copyWith(skipFirstPage: val)),
            ),
          ],
        ],
      ),
    );
  }
}
