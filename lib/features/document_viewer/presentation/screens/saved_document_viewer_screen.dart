import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/document_not_found_view.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/application/library_store.dart';
import '../../../system_states/domain/document_resolver.dart';
import '../../../scan_review/domain/crop_quad.dart';
import '../../../scan_review/domain/crop_shape.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../scan_review/domain/scan_filter.dart';
import '../../../scan_review/presentation/sheets/filter_bottom_sheet.dart';
import '../../application/viewer_providers.dart';
import '../../domain/saved_document.dart';
import '../../domain/viewer_page.dart';
import '../../domain/viewer_tool_tier.dart';
import '../dialogs/edit_version_dialog.dart';
import '../sheets/pdf_more_options_sheet.dart';
import '../widgets/post_scan_canvas.dart';
import '../widgets/post_scan_crop_toolbar.dart';
import '../widgets/post_scan_edit_toolbar.dart';
import '../widgets/saved_viewer_toolbars.dart';

/// Saved Document Viewer Screen implementing frames 1 to 5 of suite 02.
class SavedDocumentViewerScreen extends ConsumerStatefulWidget {
  const SavedDocumentViewerScreen({
    super.key,
    this.initialDocId = 'doc_saved_5',
    this.initialFrame,
    this.initialPageIndex = 0,
    this.initialState,
  });

  final String initialDocId;
  final int? initialFrame;
  final int initialPageIndex;
  final String? initialState;

  @override
  ConsumerState<SavedDocumentViewerScreen> createState() =>
      _SavedDocumentViewerScreenState();
}

class _SavedDocumentViewerScreenState
    extends ConsumerState<SavedDocumentViewerScreen> {
  late PageController _pageController;
  late int _currentPage;
  late ViewerToolTier _toolTier;
  CropShape _cropShape = CropShape.free;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPageIndex;
    _pageController = PageController(initialPage: _currentPage);

    switch (widget.initialFrame) {
      case 2:
        _toolTier = ViewerToolTier.main;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _showEditChoiceDialog(),
        );
        break;
      case 3:
        _toolTier = ViewerToolTier.edit;
        break;
      case 4:
        _toolTier = ViewerToolTier.crop;
        break;
      case 5:
        _toolTier = ViewerToolTier.pdf;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => PdfMoreOptionsSheet.show(context),
        );
        break;
      default:
        _toolTier = ViewerToolTier.main;
        break;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showEditChoiceDialog() {
    EditVersionDialog.show(context).then((EditDocumentVersion? version) {
      if (version != null) {
        setState(() => _toolTier = ViewerToolTier.edit);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialState == 'loadError') {
      final DocColors docColors = context.docColors;
      return Scaffold(
        appBar: const BackTitleBar(title: 'Document'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: docColors.destructiveTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.broken_image_rounded,
                    size: 36,
                    color: docColors.destructive,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  "Couldn't open this document. It may be damaged.",
                  style: AppTypography.bodyLg.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Try importing the file again.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: 180,
                  child: PrimaryButton(
                    label: 'Close',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.home),
                  ),
                ),
              ],
            ),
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

    ref.watch(savedDocumentsProvider);
    final SavedDocument doc = ref
        .read(savedDocumentsProvider.notifier)
        .getDocument(widget.initialDocId);

    final ViewerPage? currentPage = doc.getPage(_currentPage);

    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Symbols.arrow_back_rounded, color: onSurface),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
        title: Text(
          doc.title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: onSurface,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentPage + 1} / ${doc.pageCount}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Page View Canvas
          Expanded(
            child: PostScanCanvas(
              documentId: widget.initialDocId,
              pages: doc.pages,
              currentIndex: _currentPage,
              pageController: _pageController,
              toolTier: _toolTier,
              isOcrActive: false,
              onPageChanged: (int idx) => setState(() => _currentPage = idx),
              onCropChanged: (CropQuad crop) {
                ref
                    .read(savedDocumentsProvider.notifier)
                    .setPageCrop(widget.initialDocId, _currentPage, crop);
              },
            ),
          ),

          // Crop Tier
          if (_toolTier == ViewerToolTier.crop)
            PostScanCropToolbar(
              selectedShape: _cropShape,
              onShapeSelected: (CropShape shape) {
                setState(() => _cropShape = shape);
              },
              onAutoDetect: () => showAppSnackbar(
                context: context,
                message: 'Auto Edge Detection re-aligned',
              ),
              onFlip: () {
                ref
                    .read(savedDocumentsProvider.notifier)
                    .flipPage(widget.initialDocId, _currentPage);
              },
              onCancel: () => setState(() => _toolTier = ViewerToolTier.edit),
              onApply: () {
                setState(() => _toolTier = ViewerToolTier.edit);
                showAppSnackbar(
                  context: context,
                  message: 'Crop changes saved',
                );
              },
            ),

          // Edit Tier
          if (_toolTier == ViewerToolTier.edit)
            PostScanEditToolbar(
              onCropTap: () => setState(() => _toolTier = ViewerToolTier.crop),
              onFilterTap: () {
                if (currentPage == null) return;
                FilterBottomSheet.show(
                  context,
                  currentFilter: currentPage.filter,
                  onFilterChanged: (ScanFilter filter) {
                    ref
                        .read(savedDocumentsProvider.notifier)
                        .setPageFilter(
                          widget.initialDocId,
                          _currentPage,
                          filter,
                        );
                  },
                );
              },
              onRotateTap: () {
                ref
                    .read(savedDocumentsProvider.notifier)
                    .rotatePage(widget.initialDocId, _currentPage);
              },
              onEraseTap: () => context.push(
                '${AppRoutes.annotate}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}&tool=whiteout',
              ),
              onAnnotateTap: () => context.push(
                '${AppRoutes.annotate}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}&tool=pen',
              ),
              onSignTap: () => context.push(
                '${AppRoutes.signPlacement}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}',
              ),
              onWatermarkTap: () => context.push(
                '${AppRoutes.watermark}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}',
              ),
              onCloseTap: () => setState(() => _toolTier = ViewerToolTier.main),
            ),

          // PDF Sub-tool Tier
          if (_toolTier == ViewerToolTier.pdf)
            SavedViewerPdfSubToolbar(
              onCompress: () => context.push(AppRoutes.compressPdf),
              onWatermark: () => context.push(
                '${AppRoutes.watermark}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}',
              ),
              onFitType: () => context.push(AppRoutes.pdfPageSize),
              onPageSize: () => context.push(AppRoutes.pdfPageSize),
              onOrientation: () => context.push(AppRoutes.pdfPageSize),
              onMore: () => context.push(AppRoutes.pdfToolsHub),
            ),

          // Main 6-Tool Row
          SavedViewerMainToolbar(
            currentTier: _toolTier,
            onEditTap: _showEditChoiceDialog,
            onEditAllTap: () => context.push(AppRoutes.arrangePages),
            onOpenPdfTap: () => context.push(AppRoutes.pdfViewer),
            onShareTap: () => ExportSheet.openForDocument(
              context,
              ref,
              title: doc.title,
              pageCount: doc.pageCount,
            ),
            onSaveTap: () => ExportSheet.openForDocument(
              context,
              ref,
              title: doc.title,
              pageCount: doc.pageCount,
            ),
            onRetakeTap: () => context.push(AppRoutes.camera),
          ),
        ],
      ),
    );
  }
}
