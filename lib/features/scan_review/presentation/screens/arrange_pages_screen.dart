import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../document_viewer/application/stored_pages_provider.dart';
import '../../../document_viewer/application/viewer_providers.dart';
import '../../../document_viewer/domain/viewer_page.dart';
import '../../../document_viewer/presentation/widgets/page_picture_view.dart';
import '../../application/page_look_provider.dart';
import '../../application/scan_session_provider.dart';
import '../../domain/scan_page.dart';
import '../widgets/looked_page_view.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/theme/app_shadows.dart';

/// Two columns of pages that are put in order by dragging: those of the scan
/// in progress, or of the saved document [documentId].
class ArrangePagesScreen extends ConsumerWidget {
  const ArrangePagesScreen({super.key, this.documentId});

  final String? documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(scanSessionProvider);
    final String? saved = ref.watch(storedPagesProvider) == null
        ? null
        : documentId;
    final List<Widget> previews = saved == null
        ? <Widget>[for (final ScanPage p in session.pages) _preview(p)]
        : <Widget>[
            for (final (int i, ViewerPage p) in watchSavedDocument(
              ref,
              saved,
            ).pages.indexed)
              PagePictureView(
                picture: p.picture!,
                label: 'Page ${i + 1}',
                pixelWidth: 480,
              ),
          ];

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
                itemCount: previews.length,
                itemBuilder: (context, index) {
                  final Widget page = previews[index];

                  return DragTarget<int>(
                    onAcceptWithDetails: (details) {
                      final fromIndex = details.data;
                      if (fromIndex != index) {
                        if (saved == null) {
                          ref
                              .read(scanSessionProvider.notifier)
                              .movePage(fromIndex, index);
                        } else {
                          ref
                              .read(savedDocumentsProvider.notifier)
                              .reorderPages(saved, fromIndex, index);
                        }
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
                                  preview: page,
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
                            preview: page,
                            pageNumber: index + 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.roundedInput,
                          ),
                          child: _ArrangeThumbnailCard(
                            preview: page,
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

  static Widget _preview(ScanPage page) {
    if (page.photo != null) {
      return LookedPageView(picture: stripPicture(page, page.filter));
    }
    Widget document = MockDocumentPage(
      variant: page.variant,
      showBorder: false,
    );
    final matrix = page.filter.colorFilter;
    if (matrix != null) {
      document = ColorFiltered(colorFilter: matrix, child: document);
    }
    return RotatedBox(quarterTurns: page.rotationQuarterTurns, child: document);
  }
}

class _ArrangeThumbnailCard extends StatelessWidget {
  const _ArrangeThumbnailCard({
    required this.preview,
    required this.pageNumber,
    this.isActive = false,
  });

  final Widget preview;
  final int pageNumber;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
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
            child: ClipRRect(borderRadius: AppRadii.roundedSm, child: preview),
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
