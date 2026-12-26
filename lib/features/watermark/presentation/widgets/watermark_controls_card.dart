import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/inputs/segmented_pill.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../domain/watermark_spec.dart';
import '../../../../core/theme/surface_theme.dart';

/// Card containing all live-previewed watermark controls.
class WatermarkControlsCard extends StatelessWidget {
  const WatermarkControlsCard({
    super.key,
    required this.spec,
    required this.textController,
    required this.textError,
    required this.hasAppliedWatermark,
    required this.onChanged,
    required this.onRemoveApplied,
  });

  final WatermarkSpec spec;
  final TextEditingController textController;
  final String? textError;
  final bool hasAppliedWatermark;
  final ValueChanged<WatermarkSpec> onChanged;
  final VoidCallback onRemoveApplied;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final int opacityPct = (spec.opacity * 100).round();

    return SurfaceTheme(
      child: Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: AppRadii.roundedCard,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Watermark',
                    style: AppTypography.headlineSm.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (hasAppliedWatermark)
                  Flexible(
                    child: TextActionButton(
                      label: 'Remove watermark',
                      isDestructive: true,
                      onPressed: onRemoveApplied,
                    ),
                  ),
              ],
            ),
            AppSwitch(
              title: 'Add watermark',
              value: spec.enabled,
              onChanged: (bool val) => onChanged(spec.copyWith(enabled: val)),
            ),
            if (spec.enabled) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: textController,
                label: 'Watermark text',
                hintText: 'e.g. CONFIDENTIAL',
                maxLength: 40,
                errorText: textError,
                inputFormatters: <TextInputFormatter>[
                  LengthLimitingTextInputFormatter(40),
                ],
                onChanged: (String val) => onChanged(spec.copyWith(text: val)),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Colour',
                style: AppTypography.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final AnnotationInk ink
                        in AnnotationPalette.watermarkInks)
                      Semantics(
                        button: true,
                        selected: spec.colorKey == ink.key,
                        label: '${ink.label} watermark colour',
                        child: InkResponse(
                          onTap: () =>
                              onChanged(spec.copyWith(colorKey: ink.key)),
                          radius: 22,
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: ink.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: spec.colorKey == ink.key
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.onSurface
                                        : context.mutedText.withValues(
                                            alpha: 0.35,
                                          ),
                                    width: 2,
                                  ),
                                ),
                                child: spec.colorKey == ink.key
                                    ? const Icon(
                                        Symbols.check_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Opacity',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text('$opacityPct%', style: AppTypography.labelMd),
                ],
              ),
              Semantics(
                label: 'Opacity, $opacityPct percent',
                child: Slider(
                  value: spec.opacity.clamp(0.05, 1.0),
                  min: 0.05,
                  max: 1.0,
                  onChanged: (double v) => onChanged(spec.copyWith(opacity: v)),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Size',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${(spec.sizeNorm * 100).round()}%',
                    style: AppTypography.labelMd,
                  ),
                ],
              ),
              Semantics(
                label: 'Size, ${(spec.sizeNorm * 100).round()} percent',
                child: Slider(
                  value: spec.sizeNorm.clamp(0.04, 0.20),
                  min: 0.04,
                  max: 0.20,
                  onChanged: (double v) =>
                      onChanged(spec.copyWith(sizeNorm: v)),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SegmentedPill<WatermarkRotation>(
                expandItems: true,
                items: WatermarkRotation.values,
                selectedItem: spec.rotation,
                itemLabels: <WatermarkRotation, String>{
                  for (final WatermarkRotation r in WatermarkRotation.values)
                    r: r.label,
                },
                onSelected: (WatermarkRotation r) =>
                    onChanged(spec.copyWith(rotation: r)),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Position',
                style: AppTypography.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Opacity(
                opacity: spec.tiled ? 0.4 : 1.0,
                child: IgnorePointer(
                  ignoring: spec.tiled,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 9,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                          childAspectRatio: 2.4,
                        ),
                    itemBuilder: (BuildContext context, int idx) {
                      final bool selected = spec.positionIndex == idx;
                      return Semantics(
                        button: true,
                        selected: selected,
                        enabled: !spec.tiled,
                        label: 'Position cell ${idx + 1}',
                        child: InkWell(
                          onTap: () =>
                              onChanged(spec.copyWith(positionIndex: idx)),
                          borderRadius: AppRadii.roundedSm,
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected
                                  ? docColors.accentButton
                                  : docColors.surfaceSubdued,
                              borderRadius: AppRadii.roundedSm,
                            ),
                            child: Center(
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? docColors.onAccent
                                      : Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSwitch(
                title: 'Tile across page',
                value: spec.tiled,
                onChanged: (bool val) => onChanged(spec.copyWith(tiled: val)),
              ),
              const SizedBox(height: AppSpacing.xs),
              SegmentedPill<WatermarkScope>(
                expandItems: true,
                items: WatermarkScope.values,
                selectedItem: spec.scope,
                itemLabels: <WatermarkScope, String>{
                  for (final WatermarkScope s in WatermarkScope.values)
                    s: s.label,
                },
                onSelected: (WatermarkScope s) =>
                    onChanged(spec.copyWith(scope: s)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
