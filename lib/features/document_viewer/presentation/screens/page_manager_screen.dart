import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/labelled_dual_pill_fab.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/document_not_found_view.dart';
import '../../../home/application/library_store.dart';
import '../../../system_states/domain/document_resolver.dart';
import '../../application/stored_pages_provider.dart';
import '../../application/viewer_providers.dart';
import '../../domain/saved_document.dart';
import '../../../scan_review/presentation/dialogs/doc_name_dialog.dart';
import '../sheets/page_manager_action_drawer.dart';
import '../widgets/page_manager_grid_card.dart';
import '../widgets/page_manager_search_view.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';
import '../../../import_export/presentation/flows/import_flows.dart';
import '../../../library/domain/document_details.dart';

/// Multi-Page Manager Screen implementing frames 1 to 3 of suite 03.
class PageManagerScreen extends ConsumerStatefulWidget {
  const PageManagerScreen({
    super.key,
    this.initialDocId = 'doc_multi_4',
    this.initialState = 'grid',
    this.initialQuery = 'Invoice',
  });

  final String initialDocId;
  final String initialState;
  final String initialQuery;

  @override
  ConsumerState<PageManagerScreen> createState() => _PageManagerScreenState();
}

class _PageManagerScreenState extends ConsumerState<PageManagerScreen> {
  late bool _isSearchActive;

  @override
  void initState() {
    super.initState();
    _isSearchActive = widget.initialState == 'search';

    if (widget.initialState == 'drawer') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showActionDrawer());
    }
  }

  @override
  void didUpdateWidget(covariant PageManagerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialState != oldWidget.initialState) {
      setState(() {
        _isSearchActive = widget.initialState == 'search';
      });
      if (widget.initialState == 'drawer') {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _showActionDrawer(),
        );
      }
    }
  }

  void _showActionDrawer() {
    final SavedDocument doc = ref
        .read(savedDocumentsProvider.notifier)
        .getDocument(widget.initialDocId);

    PageManagerActionDrawer.show(
      context,
      document: doc,
      onRenameTap: () {
        Navigator.of(context).pop();
        DocNameDialog.show(
          context,
          initialName: doc.title,
          onSave: (String newName) {
            if (newName.isNotEmpty) {
              ref
                  .read(savedDocumentsProvider.notifier)
                  .rename(widget.initialDocId, newName);
            }
          },
        );
      },
      onFavoriteToggle: () {
        ref
            .read(savedDocumentsProvider.notifier)
            .toggleFavorite(widget.initialDocId);
      },
      onDeleteDoc: () {
        if (ref.read(storedPagesProvider) != null) {
          ref.read(libraryStoreProvider.notifier).deleteDocuments(<String>{
            widget.initialDocId,
          });
        }
        showAppSnackbar(context: context, message: 'Document moved to Trash');
        context.go(AppRoutes.home);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isSearchActive) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, _) {
          if (!didPop && _isSearchActive) {
            if (widget.initialState == 'search' && context.canPop()) {
              context.pop();
            } else {
              setState(() => _isSearchActive = false);
            }
          }
        },
        child: PageManagerSearchView(
          initialQuery: widget.initialQuery,
          onClose: () {
            if (_isSearchActive && widget.initialState != 'search') {
              setState(() => _isSearchActive = false);
            } else if (context.canPop()) {
              context.pop();
            } else {
              setState(() => _isSearchActive = false);
            }
          },
          onJumpToPage: (int pageIndex) {
            context.push(
              '${AppRoutes.savedViewer}?id=${widget.initialDocId}&page=$pageIndex',
            );
          },
          onOpenPdf: () => showAppSnackbar(
            context: context,
            message: 'Opening PDF document...',
          ),
        ),
      );
    }

    final List<ScanDocument> libraryDocs = ref
        .watch(libraryStoreProvider)
        .documents;
    final Set<String> fixtureIds = ref.watch(documentFixtureIdsProvider);
    final DocumentResolution<ScanDocument> resolved =
        resolveDocument<ScanDocument>(
          widget.initialDocId,
          libraryDocs,
          (ScanDocument d) => d.id,
          fixtureIds: fixtureIds,
        );
    if (resolved is DocumentNotFound<ScanDocument>) {
      return const DocumentNotFoundView();
    }

    final SavedDocument doc = watchSavedDocument(ref, widget.initialDocId);

    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: doc.title,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        titleWidget: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              doc.title,
              style: AppTypography.headlineSm.copyWith(color: onSurface),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: docColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    doc.isSynced ? 'Cloud Synced' : 'Local Only',
                    style: AppTypography.labelSm.copyWith(
                      color: docColors.successText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          IconCircleButton(
            icon: const Icon(Symbols.search_rounded),
            onPressed: () => setState(() => _isSearchActive = true),
            tooltip: 'Search document',
          ),
          IconCircleButton(
            icon: const Icon(Symbols.picture_as_pdf_rounded),
            tooltip: 'PDF',
            onPressed: () => context.push(
              '${AppRoutes.savedViewer}?id=${widget.initialDocId}&frame=5',
            ),
          ),
          IconCircleButton(
            icon: const Icon(Symbols.more_vert_rounded),
            onPressed: _showActionDrawer,
            tooltip: 'More options',
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                // Sub-metadata bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Symbols.folder_open_rounded,
                              size: 16,
                              color: muted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${doc.pageCount} Pages • ${documentSizeText(doc.sizeMb, measured: doc.scannedAt != null)} • ${ref.watch(appDateFormatterProvider).event(doc.scannedAt, now: ref.watch(libraryClockProvider)(), fallback: doc.scannedLabel)}',
                                style: AppTypography.bodySm.copyWith(
                                  color: muted,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: AppRadii.roundedPill,
                        ),
                        child: Text(
                          'Pg 1-${doc.pageCount}',
                          style: AppTypography.labelSm.copyWith(
                            color: onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2-Column Grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.66,
                        ),
                    itemCount: doc.pages.length,
                    itemBuilder: (BuildContext context, int index) {
                      return PageManagerGridCard(
                        page: doc.pages[index],
                        pageNumber: index + 1,
                        documentId: widget.initialDocId,
                        totalPages: doc.pageCount,
                        onTap: () {
                          context.push(
                            '${AppRoutes.savedViewer}?id=${widget.initialDocId}&page=$index',
                          );
                        },
                        onMoreTap: () {
                          ref
                              .read(savedDocumentsProvider.notifier)
                              .rotatePage(widget.initialDocId, index);
                          showAppSnackbar(
                            context: context,
                            message: 'Rotated Page ${index + 1}',
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),

            // Persistent Floating Dual Pill Capsule
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: LabelledDualPillFab(
                  onScanPageTap: () => context.push(
                    '${AppRoutes.camera}?add=${widget.initialDocId}',
                  ),
                  onImportTap: () =>
                      addPicturesToDocument(context, ref, widget.initialDocId),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
