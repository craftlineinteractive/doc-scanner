import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/document_not_found_view.dart';
import '../../../home/application/library_store.dart';
import '../../../system_states/domain/document_resolver.dart';
import '../../../export/application/export_controller.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../scan_review/domain/crop_quad.dart';
import '../../../scan_review/domain/crop_shape.dart';
import '../../../scan_review/domain/scan_filter.dart';
import '../../../scan_review/presentation/dialogs/doc_name_dialog.dart';
import '../../../scan_review/presentation/sheets/filter_bottom_sheet.dart';
import '../../application/stored_pages_provider.dart';
import '../../application/viewer_providers.dart';
import '../../domain/saved_document.dart';
import '../../domain/viewer_page.dart';
import '../../domain/viewer_tool_tier.dart';
import '../sheets/document_more_options_sheet.dart';
import '../widgets/post_scan_canvas.dart';
import '../widgets/post_scan_crop_toolbar.dart';
import '../widgets/post_scan_edit_toolbar.dart';
import '../widgets/post_scan_main_toolbar.dart';
import '../widgets/post_scan_ocr_panel.dart';
import '../widgets/post_scan_top_bar.dart';

/// Full interactive Post-Scan Viewer Screen representing frames 01 to 05.
class PostScanViewerScreen extends ConsumerStatefulWidget {
  const PostScanViewerScreen({
    super.key,
    this.initialDocId = 'doc_post_scan',
    this.initialTier,
    this.initialPanel,
    this.initialPageIndex = 0,
  });

  final String initialDocId;
  final String? initialTier;
  final String? initialPanel;
  final int initialPageIndex;

  @override
  ConsumerState<PostScanViewerScreen> createState() =>
      _PostScanViewerScreenState();
}

class _PostScanViewerScreenState extends ConsumerState<PostScanViewerScreen> {
  late PageController _pageController;
  late int _currentPage;
  late ViewerToolTier _toolTier;
  bool _isOcrActive = false;
  CropShape _cropShape = CropShape.free;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPageIndex;
    _pageController = PageController(initialPage: _currentPage);

    if (widget.initialTier == 'edit') {
      _toolTier = ViewerToolTier.edit;
    } else if (widget.initialTier == 'crop') {
      _toolTier = ViewerToolTier.crop;
    } else {
      _toolTier = ViewerToolTier.main;
    }

    if (widget.initialPanel == 'ocr') {
      _isOcrActive = true;
    }

    if (widget.initialPanel == 'more') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showMoreOptionsSheet();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showMoreOptionsSheet() {
    final SavedDocument doc = ref
        .read(savedDocumentsProvider.notifier)
        .getDocument(widget.initialDocId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => DocumentMoreOptionsSheet(
        document: doc,
        onRename: () {
          Navigator.of(ctx).pop();
          _showRenameDialog(doc);
        },
        onFavoriteToggle: () {
          ref
              .read(savedDocumentsProvider.notifier)
              .toggleFavorite(widget.initialDocId);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _showRenameDialog(SavedDocument doc) {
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
  }

  /// Shows what went wrong, if anything did.
  Future<void> _tell(Future<String?> work) async {
    final String? problem = await work;
    if (problem != null && mounted) {
      showAppSnackbar(context: context, message: problem);
    }
  }

  @override
  Widget build(BuildContext context) {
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

    final ViewerPage? currentPage = doc.getPage(_currentPage);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PostScanTopBar(
        title: doc.title,
        currentPage: _currentPage + 1,
        totalPages: doc.pageCount,
        isCropMode: _toolTier == ViewerToolTier.crop,
        isOcrActive: _isOcrActive,
        isFavorite: doc.isFavorite,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        onTitleTap: () => _showRenameDialog(doc),
        onFavoriteToggle: () => ref
            .read(savedDocumentsProvider.notifier)
            .toggleFavorite(widget.initialDocId),
        onMoreTap: _showMoreOptionsSheet,
        onCropApply: () {
          setState(() => _toolTier = ViewerToolTier.edit);
          showAppSnackbar(
            context: context,
            message: 'Crop applied successfully',
          );
        },
        onCropCancel: () {
          setState(() => _toolTier = ViewerToolTier.edit);
        },
      ),
      body: Column(
        children: <Widget>[
          // Interactive Canvas
          Expanded(
            child: PostScanCanvas(
              documentId: widget.initialDocId,
              pages: doc.pages,
              currentIndex: _currentPage,
              pageController: _pageController,
              toolTier: _toolTier,
              isOcrActive: _isOcrActive,
              onPageChanged: (int idx) => setState(() => _currentPage = idx),
              onCropChanged: (CropQuad crop) {
                ref
                    .read(savedDocumentsProvider.notifier)
                    .setPageCrop(widget.initialDocId, _currentPage, crop);
              },
            ),
          ),

          // Optional OCR Preview Card (Frame 04)
          if (_isOcrActive && currentPage != null)
            PostScanOcrPanel(
              extractedText: currentPage.extractedText,
              onClose: () => setState(() => _isOcrActive = false),
              onCopyAll: () => showAppSnackbar(
                context: context,
                message: 'Copied to Clipboard! Ready',
              ),
              onExportTxt: () => showAppSnackbar(
                context: context,
                message: 'Exported as TXT file',
              ),
              onTranslate: () => showAppSnackbar(
                context: context,
                message: 'Translating document...',
              ),
              onSearch: () => showAppSnackbar(
                context: context,
                message: 'Searching in document...',
              ),
            ),

          // 3rd-tier Crop Toolbar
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

          // 2nd-tier Edit Toolbar
          if (_toolTier == ViewerToolTier.edit)
            PostScanEditToolbar(
              onCropTap: () => currentPage?.picture != null
                  ? showStubNotice(
                      context,
                      StubKind.nativeFeature,
                      'Cropping a saved page',
                    )
                  : setState(() => _toolTier = ViewerToolTier.crop),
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
              onSignTap: () => context.push(
                '${AppRoutes.signPlacement}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}',
              ),
              onWatermarkTap: () => context.push(
                '${AppRoutes.watermark}?docId=${widget.initialDocId}&page=$_currentPage&pageCount=${doc.pageCount}',
              ),
              onCloseTap: () => setState(() => _toolTier = ViewerToolTier.main),
            ),

          // 1st-tier Main Toolbar
          if (_toolTier != ViewerToolTier.crop)
            PostScanMainToolbar(
              isEditActive: _toolTier == ViewerToolTier.edit,
              onEditTap: () {
                setState(() {
                  _toolTier = _toolTier == ViewerToolTier.edit
                      ? ViewerToolTier.main
                      : ViewerToolTier.edit;
                });
              },
              onOpenPdfTap: () => ExportSheet.openForDocument(
                context,
                ref,
                ids: <String>[doc.id],
                title: doc.title,
                pageCount: doc.pageCount,
                format: ExportFormat.pdf,
              ),
              onShareTap: () => ExportSheet.openForDocument(
                context,
                ref,
                ids: <String>[doc.id],
                title: doc.title,
                pageCount: doc.pageCount,
              ),
              onRetakeTap: () => currentPage?.picture != null
                  ? showStubNotice(
                      context,
                      StubKind.nativeFeature,
                      'Retaking a saved page',
                    )
                  : context.push(AppRoutes.camera),
              onPrintTap: () => currentPage?.picture != null
                  ? _tell(
                      ref
                          .read(exportControllerProvider.notifier)
                          .printDocument(doc.id, doc.title),
                    )
                  : showAppSnackbar(
                      context: context,
                      message: 'Connecting to printer...',
                    ),
              onCopyTextTap: () => currentPage?.picture != null
                  ? showStubNotice(
                      context,
                      StubKind.nativeFeature,
                      'Text recognition',
                    )
                  : setState(() => _isOcrActive = !_isOcrActive),
              onImageToTap: () => ExportSheet.openForDocument(
                context,
                ref,
                ids: <String>[doc.id],
                title: doc.title,
                pageCount: doc.pageCount,
                format: ExportFormat.jpg,
              ),
              onRotateTap: () {
                ref
                    .read(savedDocumentsProvider.notifier)
                    .rotatePage(widget.initialDocId, _currentPage);
              },
              onMoreTap: _showMoreOptionsSheet,
            ),
        ],
      ),
    );
  }
}
