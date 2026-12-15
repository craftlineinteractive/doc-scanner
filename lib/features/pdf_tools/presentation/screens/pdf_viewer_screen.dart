import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../application/pdf_viewer_providers.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_page_content.dart';
import '../../domain/pdf_source.dart';
import '../dialogs/add_password_dialog.dart';
import '../dialogs/pdf_help_dialog.dart';
import '../flows/pdf_tool_dispatcher.dart';
import '../sheets/pdf_toolkit_drawer.dart';
import '../widgets/pdf_bottom_dock.dart';
import '../widgets/pdf_page_card.dart';
import '../widgets/pdf_search_bar.dart';
import '../widgets/pdf_search_jump_card.dart';
import '../widgets/pdf_top_bar.dart';

/// Interactive PDF Viewer screen implementing Frame 1 of Suite 06.
class PdfViewerScreen extends ConsumerStatefulWidget {
  const PdfViewerScreen({
    super.key,
    this.initialState = 'default',
    this.initialQuery = 'Financial',
    this.initialPage = 0,
    this.title,
  });

  final String initialState;
  final String initialQuery;
  final int initialPage;
  final String? title;

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  late final ScrollController _scrollController;
  int _visiblePage = 0;

  @override
  void initState() {
    super.initState();
    _visiblePage = widget.initialPage;
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialState == 'search') {
        ref
            .read(pdfViewerProvider.notifier)
            .setSearchActive(true, defaultQuery: widget.initialQuery);
      } else if (widget.initialState == 'toolkit') {
        _openToolkitDrawer();
      } else if (widget.initialState == 'password') {
        AddPasswordDialog.show(context);
      } else if (widget.initialState == 'help') {
        _openHelpDialog();
      }
    });
  }

  void _openHelpDialog() {
    PdfHelpDialog.show(
      context,
      onGotIt: () {
        ref.read(pdfViewerProvider.notifier).setHelpShown(true);
      },
    );
  }

  void _scrollToPage(int pageIndex) {
    if (!_scrollController.hasClients) return;
    final double targetOffset = (pageIndex * 640.0).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _openToolkitDrawer() {
    final List<PdfSource> sources =
        ref.read(pdfToolsRepositoryProvider).getSources();
    final PdfViewerDocumentData? docData = ref.read(pdfViewerDocumentProvider);
    final String targetName = widget.title ?? docData?.fileName ?? '';
    PdfSource? currentSource;
    for (final PdfSource s in sources) {
      if (s.name == targetName) {
        currentSource = s;
        break;
      }
    }
    currentSource ??= sources.isNotEmpty ? sources.first : null;
    PdfToolkitDrawer.show(
      context,
      onToolSelected: (String tool) {
        showStubNotice(context, StubKind.nativeFeature, tool);
      },
      onNavigateToOcr: () => context.push(AppRoutes.ocrResult),
      onShowAddPassword: () => AddPasswordDialog.show(context),
      onToolIdSelected: (String toolId) => dispatchPdfTool(
        context,
        ref,
        toolId,
        currentSource: currentSource,
      ),
    );
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final List<PdfPageContent> pages =
        ref.read(pdfViewerDocumentProvider)?.pages ?? const <PdfPageContent>[];
    if (pages.isEmpty) return;
    final double offset = _scrollController.offset;
    // Estimated average card height + margins ~ 640px
    final int page = (offset / 640).floor().clamp(0, pages.length - 1);
    if (page != _visiblePage) {
      setState(() => _visiblePage = page);
      ref.read(pdfViewerProvider.notifier).setCurrentPage(page);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PdfViewerDocumentData? docData = ref.watch(pdfViewerDocumentProvider);
    if (docData == null || docData.pages.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: BackTitleBar(title: widget.title ?? 'PDF Viewer'),
        body: EmptyState(
          primaryIcon: Symbols.picture_as_pdf_rounded,
          title: 'No PDF document open',
          description:
              'Choose a PDF file from PDF Tools or Import to view it.',
          showScanHints: false,
          action: SizedBox(
            width: 200,
            child: PrimaryButton(
              label: 'Open PDF Tools',
              onPressed: () => context.push(AppRoutes.pdfToolsHub),
            ),
          ),
        ),
      );
    }

    final List<PdfPageContent> pages = docData.pages;
    final PdfViewerState state = ref.watch(pdfViewerProvider);

    final PreferredSizeWidget topBar = state.searchActive
        ? PdfSearchBar(
            initialQuery: state.searchQuery,
            totalMatches: state.matches.length,
            currentMatchIndex: state.matchIndex,
            onQueryChanged: (String q) {
              ref.read(pdfViewerProvider.notifier).setSearchQuery(q);
            },
            onPreviousMatch: () {
              ref.read(pdfViewerProvider.notifier).previousMatch();
              final match = ref.read(pdfViewerProvider).currentMatch;
              if (match != null) _scrollToPage(match.pageIndex);
            },
            onNextMatch: () {
              ref.read(pdfViewerProvider.notifier).nextMatch();
              final match = ref.read(pdfViewerProvider).currentMatch;
              if (match != null) _scrollToPage(match.pageIndex);
            },
            onClose: () {
              ref.read(pdfViewerProvider.notifier).setSearchActive(false);
            },
          )
        : PdfTopBar(
            fileName: widget.title ?? docData.fileName,
            onBack: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.home),
            onSearchTap: () {
              ref.read(pdfViewerProvider.notifier).setSearchActive(true);
            },
            onHelpTap: _openHelpDialog,
          );

    final String pillText;
    if (state.searchActive) {
      if (state.matches.isNotEmpty) {
        pillText =
            'Page ${_visiblePage + 1} of ${pages.length} • ${state.matches.length} Matches';
      } else {
        pillText = 'No matches';
      }
    } else {
      pillText = 'Page ${_visiblePage + 1} of ${pages.length}';
    }

    return PopScope(
      canPop: !state.searchActive,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop && state.searchActive) {
          ref.read(pdfViewerProvider.notifier).setSearchActive(false);
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).scaffoldBackgroundColor
            : const Color(0xFFE9ECF3),
        appBar: topBar,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // Interactive viewer for pinch-to-zoom
            InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                itemCount: pages.length,
                itemBuilder: (BuildContext context, int index) {
                  return PdfPageCard(
                    content: pages[index],
                    searchQuery: state.searchActive ? state.searchQuery : '',
                    currentMatch: state.currentMatch,
                  );
                },
              ),
            ),

            // Floating Page Count Pill
            Positioned(
              bottom: state.searchActive ? 84 : 84,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    pillText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            // Fixed Bottom Area: Search Jump Card or Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: state.searchActive ? 16 : 0,
              child: state.searchActive
                  ? (state.currentMatch != null
                        ? PdfSearchJumpCard(
                            match: state.currentMatch!,
                            totalMatches: state.matches.length,
                            onJump: () =>
                                _scrollToPage(state.currentMatch!.pageIndex),
                          )
                        : const SizedBox.shrink())
                  : PdfBottomDock(
                      onToolkitTap: _openToolkitDrawer,
                      onToolTap: (String tool) {
                        if (tool == 'Share' || tool == 'Save') {
                          ExportSheet.openForDocument(
                            context,
                            ref,
                            title: docData.baseName,
                            pageCount: pages.length,
                          );
                          return;
                        }
                        if (tool == 'Edit') {
                          context.push(
                            '${AppRoutes.annotate}?docId=${docData.docId}&page=$_visiblePage&pageCount=${pages.length}&tool=pen',
                          );
                          return;
                        }
                        if (tool == 'Watermark') {
                          context.push(
                            '${AppRoutes.watermark}?docId=${docData.docId}&page=$_visiblePage&pageCount=${pages.length}',
                          );
                          return;
                        }
                        final StubKind dockKind = switch (tool) {
                          'Print' => StubKind.print,
                          'Open In' => StubKind.openLink,
                          'Share' => StubKind.share,
                          _ => StubKind.nativeFeature,
                        };
                        showStubNotice(context, dockKind, tool);
                      },
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
