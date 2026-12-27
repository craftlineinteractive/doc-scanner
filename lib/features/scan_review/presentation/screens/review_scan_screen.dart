import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/widgets/camera/crop_overlay.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../application/page_look_provider.dart';
import '../../application/page_processor.dart';
import '../../application/review_ui_provider.dart';
import '../../application/scan_saver_provider.dart';
import '../../application/scan_session_provider.dart';
import '../../domain/scan_page.dart';
import '../dialogs/delete_page_dialog.dart';
import '../dialogs/discard_scan_dialog.dart';
import '../dialogs/doc_name_dialog.dart';
import '../dialogs/save_scan_dialog.dart';
import '../sheets/crop_shape_sheet.dart';
import '../widgets/looked_page_view.dart';
import '../widgets/review_bottom_bar.dart';
import '../widgets/review_color_bar.dart';
import '../widgets/review_crop_bar.dart';
import '../widgets/review_top_bar.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/feedback/page_count_pill.dart';
import '../../../export/application/export_controller.dart';
import '../../../folders/presentation/folder_path_navigation.dart';
import '../../../home/application/library_store.dart';
import '../../../settings/application/settings_provider.dart';

/// Fullscreen multi-page review screen for inspecting, reordering, filtering, and cropping scans.
class ReviewScanScreen extends ConsumerStatefulWidget {
  const ReviewScanScreen({super.key, this.initialMode, this.initialDialog});

  final String? initialMode;
  final String? initialDialog;

  @override
  ConsumerState<ReviewScanScreen> createState() => _ReviewScanScreenState();
}

class _ReviewScanScreenState extends ConsumerState<ReviewScanScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    final initialIndex = ref.read(scanSessionProvider).currentIndex;
    _pageController = PageController(
      initialPage: initialIndex,
      viewportFraction: 0.82,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyInitialParams();
    });
  }

  /// This screen can stay open under the camera while pages are added, so the
  /// page it shows may no longer be the current one.
  void _followCurrentPage() {
    if (!mounted || !_pageController.hasClients) return;
    // Below another screen the pages are not laid out again yet.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (_pageController.position.isScrollingNotifier.value) return;
    final int wanted = ref.read(scanSessionProvider).currentIndex;
    if (_pageController.page?.round() != wanted) {
      _pageController.jumpToPage(wanted);
    }
  }

  void _applyInitialParams() {
    if (widget.initialMode == 'crop') {
      ref.read(reviewUiProvider.notifier).setMode(ReviewToolbarMode.crop);
    } else if (widget.initialMode == 'color') {
      ref.read(reviewUiProvider.notifier).setMode(ReviewToolbarMode.color);
    }

    if (widget.initialDialog == 'delete') {
      _showDeleteDialog();
    } else if (widget.initialDialog == 'discard') {
      _showDiscardDialog();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showRenameDialog() {
    final session = ref.read(scanSessionProvider);
    DocNameDialog.show(
      context,
      initialName: session.docName,
      onSave: (name) {
        ref.read(scanSessionProvider.notifier).rename(name);
      },
    );
  }

  void _showDeleteDialog() {
    final session = ref.read(scanSessionProvider);
    final pageNum = session.currentIndex + 1;
    DeletePageDialog.show(
      context,
      pageNumber: pageNum,
      onConfirmDelete: () {
        final ScanSessionNotifier notifier = ref.read(
          scanSessionProvider.notifier,
        );
        final int at = session.currentIndex;
        final ScanPage page = session.pages[at];
        notifier.deletePage(at);
        final bool isLast = ref.read(scanSessionProvider).pageCount == 0;
        if (page.photo != null) {
          final GoRouter router = GoRouter.of(context);
          showAppSnackbar(
            context: context,
            message: 'Page deleted',
            onUndo: () {
              notifier.insertPage(at, page);
              if (isLast) router.go(AppRoutes.reviewScan);
            },
          );
        }
        if (isLast) context.go(AppRoutes.home);
      },
    );
  }

  void _showDiscardDialog() {
    final session = ref.read(scanSessionProvider);
    DiscardScanDialog.show(
      context,
      pageCount: session.pageCount,
      onConfirmDiscard: () {
        final String? folderId = session.folderId;
        unawaited(ref.read(scanSessionProvider.notifier).discard());
        if (context.canPop()) {
          context.pop();
        } else {
          openOnFolderPath(
            GoRouter.of(context),
            ref.read(libraryStoreProvider),
            folderId: folderId,
          );
        }
      },
    );
  }

  Future<void> _save() async {
    if (ref.read(scanSaverProvider) == null) {
      context.go(AppRoutes.postScanViewer);
      return;
    }
    // The empty review would flash up while the saved scan is cleared.
    final GoRouter router = GoRouter.of(context);
    // The document is made even when this screen is gone by then.
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final NavigatorState messenger = Navigator.of(context, rootNavigator: true);
    final ScanDocument? saved = await saveScanWithProgress(context, ref);
    if (saved != null) {
      if (container.read(settingsProvider).autoSaveToGallery) {
        unawaited(
          container
              .read(exportControllerProvider.notifier)
              .addToGallery(saved.id, saved.title)
              .then((String? problem) {
                if (problem == null || !messenger.mounted) return;
                showAppSnackbar(
                  context: messenger.context,
                  message: 'Not saved to the gallery: $problem',
                );
              }),
        );
      }
      openOnFolderPath(
        router,
        container.read(libraryStoreProvider),
        folderId: saved.folderId,
        location: '${AppRoutes.postScanViewer}?id=${saved.id}',
      );
    }
  }

  void _handleBack() {
    // Shows discard dialog if dirty or exits
    _showDiscardDialog();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(scanSessionProvider);
    if (session.pages.isEmpty) {
      return const Scaffold(
        appBar: BackTitleBar(title: 'Review'),
        body: EmptyState(
          primaryIcon: Symbols.document_scanner_rounded,
          title: 'No pages to review',
          description: 'Capture a page first to review and enhance it.',
          showScanHints: false,
        ),
      );
    }
    // Also built again when it comes back to the front.
    ModalRoute.isCurrentOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followCurrentPage());
    if (session.pages.any((ScanPage p) => p.photo != null)) {
      ref.watch(pageProcessorProvider);
    }
    final uiState = ref.watch(reviewUiProvider);
    final isCropOpen = uiState.mode == ReviewToolbarMode.crop;
    final isColorOpen = uiState.mode == ReviewToolbarMode.color;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Bar
            ReviewTopBar(
              docName: session.docName,
              onBack: _handleBack,
              onRename: _showRenameDialog,
              onAdd: session.pages.first.photo == null
                  ? null
                  : () => context.push(AppRoutes.camera),
            ),

            // Canvas with PageView
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  PageView.builder(
                    controller: _pageController,
                    itemCount: session.pageCount,
                    onPageChanged: (index) {
                      if (ModalRoute.of(context)?.isCurrent != true) return;
                      ref.read(scanSessionProvider.notifier).goTo(index);
                    },
                    itemBuilder: (context, index) {
                      final page = session.pages[index];
                      final bool isActivePage = index == session.currentIndex;

                      return Center(
                        child: _ReviewPageCard(
                          page: page,
                          showCrop: isActivePage && isCropOpen,
                          onCropChanged: (quad) {
                            ref
                                .read(scanSessionProvider.notifier)
                                .setCrop(index, quad);
                          },
                        ),
                      );
                    },
                  ),

                  // Page counter floating pill (bottom center)
                  Positioned(
                    bottom: 16,
                    child: PageCountPill(
                      text:
                          '${session.currentIndex + 1} / ${session.pageCount}',
                    ),
                  ),
                ],
              ),
            ),

            // Sub-toolbar if Crop is open
            if (isCropOpen)
              ReviewCropBar(
                onFreeCrop: () {
                  final page = session.currentPage ?? session.pages.first;
                  CropShapeSheet.show(
                    context,
                    currentShape: page.shape,
                    onShapeSelected: (shape) {
                      ref
                          .read(scanSessionProvider.notifier)
                          .setShape(session.currentIndex, shape);
                    },
                  );
                },
                onAutoDetect: () {
                  ref
                      .read(scanSessionProvider.notifier)
                      .autoDetect(session.currentIndex);
                },
                onFlip: () {
                  ref
                      .read(scanSessionProvider.notifier)
                      .flip(session.currentIndex);
                },
                onCancel: () {
                  ref.read(reviewUiProvider.notifier).resetMode();
                },
                onConfirm: () {
                  ref.read(reviewUiProvider.notifier).resetMode();
                },
              ),

            // Sub-toolbar if Color is open
            if (isColorOpen)
              ReviewColorBar(
                selectedFilter:
                    (session.currentPage ?? session.pages.first).filter,
                applyToAll: uiState.applyToAll,
                page: session.currentPage,
                onSelectFilter: (filter) {
                  if (uiState.applyToAll) {
                    ref
                        .read(scanSessionProvider.notifier)
                        .applyFilterToAll(filter);
                  } else {
                    ref
                        .read(scanSessionProvider.notifier)
                        .setFilter(session.currentIndex, filter);
                  }
                },
                onToggleApplyToAll: () {
                  ref.read(reviewUiProvider.notifier).toggleApplyToAll();
                },
              ),

            // Main Bottom Toolbar
            ReviewBottomBar(
              activeMode: uiState.mode,
              onTapCrop: () {
                if (session.currentPage?.photo != null) {
                  context.push(AppRoutes.adjust);
                  return;
                }
                final newMode = isCropOpen
                    ? ReviewToolbarMode.none
                    : ReviewToolbarMode.crop;
                ref.read(reviewUiProvider.notifier).setMode(newMode);
              },
              onTapColor: () {
                final newMode = isColorOpen
                    ? ReviewToolbarMode.none
                    : ReviewToolbarMode.color;
                ref.read(reviewUiProvider.notifier).setMode(newMode);
              },
              onTapRotate: () {
                ref
                    .read(scanSessionProvider.notifier)
                    .rotate(session.currentIndex);
              },
              onTapArrange: () {
                context.push(AppRoutes.arrangePagesShort);
              },
              onTapRetake: () {
                final ScanPage? page = session.currentPage;
                if (page?.photo != null) {
                  ref.read(scanSessionProvider.notifier).startRetake(page!.id);
                }
                context.push(AppRoutes.camera);
              },
              onTapDelete: _showDeleteDialog,
              onTapSave: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewPageCard extends StatelessWidget {
  const _ReviewPageCard({
    required this.page,
    required this.showCrop,
    this.onCropChanged,
  });

  final ScanPage page;
  final bool showCrop;
  final ValueChanged<dynamic>? onCropChanged;

  @override
  Widget build(BuildContext context) {
    if (page.photo != null) {
      return LookedPageView(
        picture: (cut: PageCut(page), look: page.look, isSmall: false),
      );
    }
    Widget document = MockDocumentPage(
      variant: page.variant,
      showBorder: false,
    );

    final matrix = page.filter.colorFilter;
    if (matrix != null) {
      document = ColorFiltered(colorFilter: matrix, child: document);
    }

    if (page.isFlipped) {
      document = Transform.scale(scaleX: -1.0, child: document);
    }

    return Container(
      width: 260,
      height: 375,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadii.roundedMd,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          RotatedBox(
            quarterTurns: page.rotationQuarterTurns,
            child: Padding(padding: const EdgeInsets.all(12), child: document),
          ),
          if (showCrop)
            CropOverlay(
              initialTopLeft: page.crop.topLeft,
              initialTopRight: page.crop.topRight,
              initialBottomRight: page.crop.bottomRight,
              initialBottomLeft: page.crop.bottomLeft,
            ),
        ],
      ),
    );
  }
}
