import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/chips/tag_chip.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';
import '../../../tags/domain/tag_rules.dart';
import '../../application/library_store.dart';

/// Horizontal tag filter chip row shown on Home when Tags setting is enabled.
class HomeTagsRow extends ConsumerWidget {
  const HomeTagsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Tag> tags = ref.watch(tagsStoreProvider).tags;
    final String? activeTagId = ref.watch(homeTagFilterProvider);
    final List<ScanDocument> docs = ref.watch(
      libraryStoreProvider.select((s) => s.documents),
    );
    final Map<String, int> counts = tagCounts(
      docs.map((ScanDocument d) => d.tagIds),
    );
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            selected: activeTagId == null,
            label: 'All tags',
            child: InkWell(
              onTap: () => ref.read(homeTagFilterProvider.notifier).clear(),
              borderRadius: AppRadii.roundedPill,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: activeTagId == null
                      ? docColors.primaryTint
                      : Theme.of(context).cardTheme.color,
                  borderRadius: AppRadii.roundedPill,
                  border: Border.all(
                    color: activeTagId == null ? primary : docColors.hairline,
                    width: activeTagId == null ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  'All',
                  style: AppTypography.labelMd.copyWith(
                    color: activeTagId == null
                        ? primary
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: activeTagId == null
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          for (final Tag tag in tags) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            TagChip(
              name: tag.name,
              colorKey: tag.colorKey,
              count: counts[tag.id] ?? 0,
              selected: activeTagId == tag.id,
              onTap: () => ref.read(homeTagFilterProvider.notifier).select(tag.id),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            button: true,
            label: 'Manage tags',
            child: InkWell(
              onTap: () => GoRouter.maybeOf(context)?.push(AppRoutes.manageTags),
              borderRadius: AppRadii.roundedPill,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: AppRadii.roundedPill,
                  border: Border.all(color: docColors.hairline),
                ),
                child: Text(
                  'Manage',
                  style: AppTypography.labelMd.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
