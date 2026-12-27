import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/providers/scan_engine_provider.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/camera/portrait_lock.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../../core/scan_engine/domain/scan_engine.dart';
import '../../../../core/scan_engine/domain/scan_failure.dart';
import '../../../../core/scan_engine/domain/scan_failure_message.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../camera/application/camera_settings_provider.dart';
import '../../application/page_photo_provider.dart';
import '../../application/page_processor.dart';
import '../../application/scan_session_provider.dart';
import '../../domain/crop_shape.dart';
import '../../domain/page_photo.dart';
import '../../domain/scan_page.dart';
import '../dialogs/doc_name_dialog.dart';
import '../sheets/crop_shape_sheet.dart';
import '../sheets/filter_bottom_sheet.dart';
import '../widgets/adjust_canvas.dart';
import '../widgets/adjust_controls.dart';
import '../widgets/photo_adjust_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

/// Fullscreen dark adjust screen shown after camera capture for border cropping and filters.
class AdjustScreen extends ConsumerStatefulWidget {
  const AdjustScreen({
    super.key,
    this.initialSheet,
    this.initialDialog,
    this.initialDrag,
    this.onFinished,
  });

  final String? initialSheet;
  final String? initialDialog;
  final String? initialDrag;

  /// Called instead of opening the review screen.
  final VoidCallback? onFinished;

  @override
  ConsumerState<AdjustScreen> createState() => _AdjustScreenState();
}

class _AdjustScreenState extends ConsumerState<AdjustScreen> {
  final PhotoAdjustController _photo = PhotoAdjustController();
  ScanTask<FlatPage>? _flattening;

  @override
  void dispose() {
    // Leaving mid-way stops the work; nothing was changed yet.
    _flattening?.cancel();
    _photo.dispose();
    super.dispose();
  }

  void _finish() {
    final VoidCallback? finished = widget.onFinished;
    if (finished != null) {
      finished();
    } else {
      context.go(AppRoutes.reviewScan);
    }
  }

  /// Makes the flat page from the real photo, then goes on.
  Future<void> _flatten(ScanPage page, PagePhoto photo) async {
    final List<PagePoint>? corners = _photo.corners;
    if (corners == null || _flattening != null) return;
    final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
    // Asked once per page: a page that was made or turned before stays as it is.
    final bool isNew =
        photo.degrees == null &&
        photo.flat == null &&
        page.rotationQuarterTurns == 0;
    final String rotation = ref.read(cameraSettingsProvider).imageRotation;
    final ScanTask<FlatPage> task = ref
        .read(scanEngineProvider)
        .flatten(flattenRequestFor(page, photo, corners));
    setState(() => _flattening = task);
    try {
      final FlatPage flat = await task.result;
      if (!mounted) return;
      if (isNew && turnsForSetting(rotation, flat.width / flat.height) > 0) {
        session
          ..updatePhoto(
            page.id,
            (PagePhoto p) => PagePhoto(
              path: p.path,
              corners: corners,
              degrees: flat.degrees,
              focal: p.focal,
            ),
          )
          ..rotate(ref.read(scanSessionProvider).currentIndex);
        _finish();
        return;
      }
      session.updatePhoto(
        page.id,
        (PagePhoto p) => p.withCorners(corners).withFlat(flat),
      );
      _finish();
    } on ScanException catch (e) {
      if (!mounted || e.failure == ScanFailure.cancelled) return;
      showAppSnackbar(
        context: context,
        message: userMessage(appFailureFor(e.failure)).body,
      );
    } finally {
      _flattening = null;
      if (mounted) setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialParams();
    });
  }

  void _handleInitialParams() {
    if (widget.initialSheet == 'filters') {
      _showFilterSheet();
    } else if (widget.initialSheet == 'shape') {
      _showCropShapeSheet();
    }

    if (widget.initialDialog == 'doc_name') {
      _showDocNameDialog();
    }
  }

  void _showFilterSheet() {
    final session = ref.read(scanSessionProvider);
    final activePage = session.currentPage ?? session.pages.first;
    final List<PagePoint>? corners = _photo.corners;
    FilterBottomSheet.show(
      context,
      // Shows the page inside the corners that are on screen now.
      page: corners == null
          ? null
          : activePage.copyWith(photo: activePage.photo!.withCorners(corners)),
      currentFilter: activePage.filter,
      onFilterChanged: (filter) {
        ref
            .read(scanSessionProvider.notifier)
            .setFilter(session.currentIndex, filter);
      },
    );
  }

  void _showCropShapeSheet() {
    final session = ref.read(scanSessionProvider);
    final activePage = session.currentPage ?? session.pages.first;
    CropShapeSheet.show(
      context,
      currentShape: activePage.shape,
      onShapeSelected: (shape) {
        ref
            .read(scanSessionProvider.notifier)
            .setShape(session.currentIndex, shape);
        if (activePage.photo != null && shape == CropShape.original) {
          _photo.showFull();
        }
      },
    );
  }

  void _showDocNameDialog() {
    final session = ref.read(scanSessionProvider);
    DocNameDialog.show(
      context,
      initialName: session.docName,
      onSave: (name) {
        ref.read(scanSessionProvider.notifier).rename(name);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(scanSessionProvider);
    if (session.pages.isEmpty) {
      return Scaffold(
        appBar: const BackTitleBar(title: 'Adjust'),
        body: const EmptyState(
          primaryIcon: Symbols.crop_rounded,
          title: 'No captured pages',
          description: 'Capture a page with the camera to adjust and crop it.',
          showScanHints: false,
        ),
      );
    }
    final activePage = session.currentPage ?? session.pages.first;
    final bool forceDrag = widget.initialDrag == 'true';
    final PagePhoto? photo = activePage.photo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PortraitLock(
        isOn: photo != null,
        child: Theme(
          data: AppTheme.camera,
          child: Scaffold(
            backgroundColor: AppColors.cameraBackground,
            body: SafeArea(
              child: Column(
                children: <Widget>[
                  BackTitleBar(
                    title: 'Adjust',
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.camera);
                      }
                    },
                    actions: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: AppRadii.roundedPill,
                        ),
                        child: Text(
                          '${session.currentIndex + 1}/${session.pageCount}',
                          style: AppTypography.labelSm.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Document Canvas Area with interactive quad
                  Expanded(
                    child: Center(
                      child: photo == null
                          ? AdjustCanvas(
                              page: activePage,
                              forceShowMagnifier: forceDrag,
                              onCropChanged: (quad) {
                                ref
                                    .read(scanSessionProvider.notifier)
                                    .setCrop(session.currentIndex, quad);
                              },
                            )
                          : AbsorbPointer(
                              absorbing: _flattening != null,
                              child: PhotoAdjustView(
                                key: ValueKey<String>(activePage.id),
                                page: activePage,
                                photo: photo,
                                controller: _photo,
                                onCornersChanged: (List<PagePoint> corners) =>
                                    ref
                                        .read(scanSessionProvider.notifier)
                                        .updatePhoto(
                                          activePage.id,
                                          (PagePhoto p) =>
                                              p.withCorners(corners),
                                        ),
                              ),
                            ),
                    ),
                  ),

                  // Helper instruction hint
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: ListenableBuilder(
                      listenable: _photo,
                      builder: (BuildContext context, _) {
                        // Stands out while the found page should be checked.
                        final Color tone = _photo.shouldCheck
                            ? AppColors.cameraAccent
                            : AppColors.darkTextMuted;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(Symbols.info_rounded, size: 14, color: tone),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Drag the points to adjust the borders.',
                                style: AppTypography.bodySm.copyWith(
                                  color: tone,
                                ),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Controls Panel
                  AdjustControls(
                    currentFilter: activePage.filter,
                    showCropAfterCapture: session.showCropAfterCapture,
                    onOpenFilters: _showFilterSheet,
                    onRotate: () {
                      ref
                          .read(scanSessionProvider.notifier)
                          .rotate(session.currentIndex);
                    },
                    onOpenCropShape: _showCropShapeSheet,
                    onOpenDocName: _showDocNameDialog,
                    onToggleCropAfterCapture: (val) {
                      ref
                          .read(scanSessionProvider.notifier)
                          .setShowCropAfterCapture(val);
                    },
                    onRetake: () {
                      if (photo != null) {
                        // The old photo stays until there is a new one.
                        ref
                            .read(scanSessionProvider.notifier)
                            .startRetake(activePage.id);
                        context.go(AppRoutes.camera);
                        return;
                      }
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.camera);
                      }
                    },
                    isBusy: _flattening != null,
                    onContinue: photo == null
                        ? _finish
                        : () => _flatten(activePage, photo),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
