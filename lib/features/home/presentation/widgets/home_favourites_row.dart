import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';

/// Horizontal favourites strip shown on Home when Tags & Favourites are both on.
class HomeFavouritesRow extends StatelessWidget {
  const HomeFavouritesRow({super.key, required this.favourites});

  final List<ScanDocument> favourites;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Favourites',
                style: AppTypography.headlineSm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            TextActionButton(
              label: 'See all',
              onPressed: () =>
                  GoRouter.maybeOf(context)?.push(AppRoutes.favourites),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: favourites.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final ScanDocument doc = favourites[index];
              return InkWell(
                onTap: () => GoRouter.maybeOf(context)?.push(
                  '${AppRoutes.pageManager}?id=${doc.id}',
                ),
                borderRadius: AppRadii.roundedCard,
                child: Container(
                  width: 120,
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: AppRadii.roundedCard,
                    border: Border.all(color: docColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Stack(
                          children: <Widget>[
                            Center(
                              child: MockDocumentPage(
                                variant: doc.thumbnailVariant,
                                showBorder: true,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Icon(
                                Symbols.star_rounded,
                                size: 14,
                                color: docColors.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doc.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
