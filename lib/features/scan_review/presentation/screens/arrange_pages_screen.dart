import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../application/page_look_provider.dart';
import '../../application/scan_session_provider.dart';
import '../../domain/scan_page.dart';
import '../widgets/looked_page_view.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/theme/app_shadows.dart';

/// Screen displaying a 2-column reorderable grid of scanned pages for resequencing.
class ArrangePagesScreen extends ConsumerWidget {
  const ArrangePagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(scanSessionProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BackTitleBar(
              title: 'Arrange pages',
              leading: IconCircleButton(
                icon: const Icon(Symbols.close_rounded),
                tooltip: 'Close',
                onPressed: () => context.pop(),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Symbols.touch_app_rounded,
                    size: 18,
                    color: context.mutedText,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Long press, then drag to reorder',
                      style: AppTypography.bodySm.copyWith(
                        color: context.mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2-Column Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.78,
                ),
                itemCount: session.pageCount,
                itemBuilder: (context, index) {
                  final page = session.pages[index];

                  return DragTarget<int>(
                    onAcceptWithDetails: (details) {
                      final fromIndex = details.data;
                      if (fromIndex != index) {
                        ref
                            .read(scanSessionProvider.notifier)
                            .movePage(fromIndex, index);
                      }
                    },
                    builder: (context, candidateData, rejectedData) {
                      return LongPressDraggable<int>(
                        data: index,
                        feedback: Material(
                          color: Colors.transparent,
                          elevation: 0,
                          borderRadius: AppRadii.roundedInput,
                          child: Transform.rotate(
                            angle: 0.035, // ~ 2 degrees tilt
                            child: Transform.scale(
                              scale: 1.05,
                              child: Container(
                                width: 160,
                                height: 205,
                                decoration: BoxDecoration(
                                  borderRadius: AppRadii.roundedCard,
                                  boxShadow: AppShadows.floating,
                                ),
                                child: _ArrangeThumbnailCard(
                                  page: page,
                                  pageNumber: index + 1,
                                  isActive: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.3,
                          child: _ArrangeThumbnailCard(
                            page: page,
                            pageNumber: index + 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.roundedInput,
                          ),
                          child: _ArrangeThumbnailCard(
                            page: page,
                            pageNumber: index + 1,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrangeThumbnailCard extends StatelessWidget {
  const _ArrangeThumbnailCard({
    required this.page,
    required this.pageNumber,
    this.isActive = false,
  });

  final ScanPage page;
  final int pageNumber;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    Widget document = MockDocumentPage(
      variant: page.variant,
      showBorder: false,
    );

    final matrix = page.filter.colorFilter;
    if (matrix != null) {
      document = ColorFiltered(colorFilter: matrix, child: document);
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: <Widget>[
          // Page preview
          Expanded(
            child: ClipRRect(
              borderRadius: AppRadii.roundedSm,
              child: page.photo != null
                  ? LookedPageView(picture: stripPicture(page, page.filter))
                  : RotatedBox(
                      quarterTurns: page.rotationQuarterTurns,
                      child: document,
                    ),
            ),
          ),
          const SizedBox(height: 8),

          // Number badge
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isActive
                  ? context.docColors.accentButton
                  : context.docColors.surfaceSubdued,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$pageNumber',
              style: AppTypography.labelSm.copyWith(
                color: isActive
                    ? context.docColors.onAccent
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
