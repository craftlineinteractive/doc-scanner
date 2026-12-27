import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../../library/presentation/widgets/document_thumbnail.dart';
import '../../../app_lock/application/app_lock_providers.dart';
import '../../../app_lock/domain/document_lock_rules.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../app_lock/presentation/widgets/locked_document_placeholder.dart';

/// Horizontal favourites strip shown on Home when Tags & Favourites are both on.
class HomeFavouritesRow extends ConsumerWidget {
  const HomeFavouritesRow({super.key, required this.favourites});

  final List<ScanDocument> favourites;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final bool hasPin = ref.watch(pinVaultProvider).hasPin;
    final Set<String> sessionUnlocked = ref.watch(
      sessionUnlockedDocumentsProvider,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Favourites',
                style: AppTypography.sectionTitle.copyWith(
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
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: favourites.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final ScanDocument doc = favourites[index];
              final bool hideThumb = !thumbnailVisible(
                isLocked: doc.isLocked,
                hasPin: hasPin,
                isSessionUnlocked: sessionUnlocked.contains(doc.id),
              );
              return InkWell(
                onTap: () async {
                  final bool ok = await requireDocumentUnlock(
                    context,
                    ref,
                    doc,
                  );
                  if (ok && context.mounted) {
                    GoRouter.maybeOf(
                      context,
                    )?.push('${AppRoutes.pageManager}?id=${doc.id}');
                  }
                },
                borderRadius: AppRadii.roundedCard,
                child: Container(
                  width: 120,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: AppRadii.roundedCard,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Stack(
                          children: <Widget>[
                            Center(
                              child: hideThumb
                                  ? const SizedBox(
                                      width: 56,
                                      height: 72,
                                      child: LockedDocumentPlaceholder(
                                        iconSize: 22,
                                      ),
                                    )
                                  : DocumentThumbnail(
                                      documentId: doc.id,
                                      modifiedAt: doc.modifiedAt,
                                      placeholder: MockDocumentPage(
                                        variant: doc.thumbnailVariant,
                                        showBorder: true,
                                      ),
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
