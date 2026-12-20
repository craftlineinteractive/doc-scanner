import 'package:flutter/material.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../domain/storage_usage.dart';

class StorageHeaderCard extends StatelessWidget {
  const StorageHeaderCard({
    super.key,
    required this.usage,
    required this.freeMb,
  });

  final StorageUsage usage;
  final double? freeMb;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    final List<({StorageCategory cat, double value, Color color})> nonZero =
        <({StorageCategory cat, double value, Color color})>[];
    for (final StorageCategory cat in StorageCategory.values) {
      final double v = usage.valueFor(cat);
      if (v > 0) {
        nonZero.add((
          cat: cat,
          value: v,
          color: storageCategoryColor(context, cat),
        ));
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: doc.hairline),
        boxShadow: AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${formatSize(usage.totalMb)} used by Doc Scanner',
            style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            label: _barSemanticsLabel(usage),
            child: ClipRRect(
              borderRadius: AppRadii.roundedPill,
              child: Container(
                height: 14,
                color: doc.hairline,
                child: nonZero.isEmpty
                    ? const SizedBox.expand()
                    : Row(
                        children: nonZero.map((seg) {
                          final int flex = (usage.fraction(seg.cat) * 1000)
                              .round()
                              .clamp(25, 1000);
                          return Flexible(
                            flex: flex,
                            child: Container(color: seg.color),
                          );
                        }).toList(),
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            freeMb == null
                ? 'Device free space unavailable'
                : '${formatSize(freeMb!)} free on this device',
            style: AppTypography.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _barSemanticsLabel(StorageUsage usage) {
    if (usage.totalMb <= 0) return 'No storage used by Doc Scanner';
    return StorageCategory.values
        .where((StorageCategory c) => usage.valueFor(c) > 0)
        .map((StorageCategory c) {
          final int pct = (usage.fraction(c) * 100).round();
          return '${c.label}, ${formatSize(usage.valueFor(c))}, $pct percent';
        })
        .join('; ');
  }
}

class StorageLegendRow extends StatelessWidget {
  const StorageLegendRow({
    super.key,
    required this.category,
    required this.usage,
  });

  final StorageCategory category;
  final StorageUsage usage;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double val = usage.valueFor(category);
    final int pct = (usage.fraction(category) * 100).round();
    final Color dotColor = storageCategoryColor(context, category);

    return Semantics(
      label: '${category.label}, ${formatSize(val)}, $pct percent',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: <Widget>[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                category.label,
                style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
              ),
            ),
            Text(
              '${formatSize(val)} · $pct%',
              style: AppTypography.bodyMd.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color storageCategoryColor(BuildContext context, StorageCategory category) {
  final DocColors doc = context.docColors;
  switch (category) {
    case StorageCategory.documents:
      return doc.categoryIndigo;
    case StorageCategory.ocrLanguages:
      return doc.categoryEmerald;
    case StorageCategory.cache:
      return doc.categoryAmber;
    case StorageCategory.trash:
      return doc.categoryRose;
    case StorageCategory.localBackups:
      return doc.categorySky;
  }
}
