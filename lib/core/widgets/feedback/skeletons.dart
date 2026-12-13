import 'package:flutter/material.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/doc_colors.dart';
import 'shimmer_box.dart';

/// Skeleton loading placeholder matching the Home screen layout.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenMargin),
      children: <Widget>[
        const ShimmerBox(
          width: double.infinity,
          height: 44,
          borderRadius: AppRadii.roundedPill,
        ),
        const SizedBox(height: AppSpacing.md),
        const ShimmerBox(
          width: double.infinity,
          height: 68,
          borderRadius: AppRadii.roundedCard,
        ),
        const SizedBox(height: AppSpacing.lg),
        const ShimmerBox(width: 96, height: 18),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: const <Widget>[
            Expanded(
              child: ShimmerBox(
                width: double.infinity,
                height: 100,
                borderRadius: AppRadii.roundedCard,
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ShimmerBox(
                width: double.infinity,
                height: 100,
                borderRadius: AppRadii.roundedCard,
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ShimmerBox(
                width: double.infinity,
                height: 100,
                borderRadius: AppRadii.roundedCard,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const ShimmerBox(width: 120, height: 18),
        const SizedBox(height: AppSpacing.sm),
        const DocumentListSkeleton(itemCount: 5, shrinkWrap: true),
      ],
    );
  }
}

/// Skeleton list of document cards using [ShimmerBox].
class DocumentListSkeleton extends StatelessWidget {
  const DocumentListSkeleton({
    super.key,
    this.itemCount = 5,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: shrinkWrap
          ? EdgeInsets.zero
          : const EdgeInsets.all(AppSpacing.screenMargin),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (BuildContext context, int index) {
        return Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: AppRadii.roundedCard,
            border: Border.all(color: docColors.hairline),
          ),
          child: Row(
            children: const <Widget>[
              ShimmerBox(width: 44, height: 56),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ShimmerBox(width: 160, height: 16),
                    SizedBox(height: AppSpacing.xs),
                    ShimmerBox(width: 104, height: 12),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Skeleton grid for 2-column or 3-column page managers and tools.
class PageGridSkeleton extends StatelessWidget {
  const PageGridSkeleton({super.key, this.crossAxisCount = 2, this.itemCount = 6});

  final int crossAxisCount;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.screenMargin),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.78,
      ),
      itemCount: itemCount,
      itemBuilder: (BuildContext context, int index) {
        return const ShimmerBox(
          width: double.infinity,
          height: double.infinity,
          borderRadius: AppRadii.roundedCard,
        );
      },
    );
  }
}
