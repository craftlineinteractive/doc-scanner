import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/chips/app_choice_chip.dart';
import '../../../../core/widgets/chips/tag_chip.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';

/// Horizontal tag filter chip row shown on Home when Tags setting is enabled.
class HomeTagsRow extends ConsumerWidget {
  const HomeTagsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Tag> tags = ref.watch(tagsStoreProvider).tags;
    final String? activeTagId = ref.watch(homeTagFilterProvider);
    final Map<String, int> counts = ref.watch(activeTagCountsProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          AppChoiceChip(
            label: 'All',
            semanticLabel: 'All tags',
            selected: activeTagId == null,
            onTap: () => ref.read(homeTagFilterProvider.notifier).clear(),
          ),
          for (final Tag tag in tags) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            TagChip(
              name: tag.name,
              colorKey: tag.colorKey,
              count: counts[tag.id] ?? 0,
              selected: activeTagId == tag.id,
              onTap: () =>
                  ref.read(homeTagFilterProvider.notifier).select(tag.id),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          AppChoiceChip(
            label: 'Manage',
            semanticLabel: 'Manage tags',
            selected: false,
            onTap: () => GoRouter.maybeOf(context)?.push(AppRoutes.manageTags),
          ),
        ],
      ),
    );
  }
}
