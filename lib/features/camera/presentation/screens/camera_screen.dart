import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/camera/camera_top_bar.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/permission_denied_view.dart';
import '../../../../core/widgets/camera/portrait_lock.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../guide/application/guide_provider.dart';
import '../../../guide/domain/guide_rules.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';
import '../../../onboarding/application/permissions_provider.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../scan_review/presentation/dialogs/continue_scan_dialog.dart';
import '../../../scan_review/application/page_processor.dart';
import '../../../settings/application/settings_provider.dart';
import '../../application/live_camera_provider.dart';
import '../../domain/outline_tracker.dart';
import '../../domain/scan_camera.dart';
import '../widgets/live_preview.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../scan_review/application/scan_session_provider.dart';
import '../../../scan_review/application/scan_draft_provider.dart';
import '../../application/book_scan_type_provider.dart';
import '../../application/camera_mode.dart';
import '../../application/camera_mode_provider.dart';
import '../../application/camera_settings_provider.dart';
import '../../application/flash_mode.dart';
import '../../application/flash_provider.dart';
import '../../application/id_scan_sides.dart';
import '../../application/id_scan_sides_provider.dart';
import '../../application/photo_size_provider.dart';
import '../../../qr/application/qr_history_provider.dart';
import '../../../qr/domain/qr_payload.dart';
import '../../../qr/presentation/sheets/qr_result_sheet.dart';
import '../dialogs/book_mode_dialog.dart';
import '../dialogs/id_card_mode_dialog.dart';
import '../dialogs/ocr_mode_dialog.dart';
import '../dialogs/photo_size_dialog.dart';
import '../sheets/scan_quality_sheet.dart';
import '../widgets/camera_bottom_controls.dart';
import '../widgets/camera_settings_panel.dart';
import '../widgets/camera_viewfinder.dart';
import '../widgets/last_page_button.dart';
import '../../../../core/platform/device_files.dart';
import '../../../../core/scan_engine/domain/scan_failure.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../export/application/export_controller.dart';
import '../../../export/domain/export_job.dart';
import '../../../import_export/presentation/flows/import_flows.dart';
import '../../../system_states/application/device_files_provider.dart';
import '../../application/book_scan_type.dart';
import '../../application/capture_modes.dart';

/// Fullscreen dark camera screen supporting multiple scan modes, live overlays, and settings.
class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({
    super.key,
    this.initialMode,
    this.initialPanel,
    this.initialDialog,
    this.initialFlash,
    this.initialQrType,
    this.folderId,
    this.addTo,
  });

  final String? initialMode;
  final String? initialPanel;
  final String? initialDialog;
  final String? initialFlash;
  final String? initialQrType;

  /// Folder a new scan is saved to.
  final String? folderId;

  /// Saved document that gets the pages.
  final String? addTo;

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  bool _idCardFlipped = false;
  bool _isSettingsOpen = false;
  bool _showingQrModal = false;
  int _qrMockIndex = 0;
  bool _paramsPending = false;

  /// The camera runs only while nothing covers this screen and access is
  /// allowed.
  bool _isRunning = false;
  bool _isShooting = false;

  /// The edges of the last photo are being looked for.
  bool _isChecking = false;

  /// First side of the card that is being taken.
  String? _frontId;
  bool _wasPhoneCameraUsed = false;
  Orientation? _orientation;
  StreamSubscription<void>? _keys;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ref.read(scanCameraProvider) == null) return;
    TickerMode.valuesOf(context);
    final Orientation now = MediaQuery.orientationOf(context);
    final bool turned = _orientation != null && _orientation != now;
    _orientation = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateCamera();
      if (turned && _isRunning) {
        unawaited(ref.read(liveCameraProvider.notifier).relayout());
      }
    });
  }

  void _updateCamera() {
    if (ref.read(scanCameraProvider) == null) return;
    final LiveCameraNotifier camera = ref.read(liveCameraProvider.notifier);
    final bool wanted =
        TickerMode.valuesOf(context).enabled &&
        ref.read(permissionsProvider).isCameraGranted;
    if (wanted == _isRunning) return;
    if (wanted &&
        ref.read(settingsProvider).systemCamera &&
        ref.read(deviceFilesProvider) != null) {
      if (!_wasPhoneCameraUsed) unawaited(_usePhoneCamera());
      return;
    }
    _isRunning = wanted;
    if (!wanted) {
      unawaited(camera.stop());
      return;
    }
    unawaited(camera.start());
    _keys ??= camera.volumeKeys.listen((_) => _onShutterTap());
    camera.useVolumeKeys(ref.read(settingsProvider).volumeButtonsCapture);
  }

  @override
  void dispose() {
    unawaited(_keys?.cancel());
    super.dispose();
  }

  /// Takes a real photo and goes on as the settings say.
  Future<void> _shoot() async {
    // Two quick taps, or a tap during the countdown, make one photo.
    if (_isShooting || ModalRoute.of(context)?.isCurrent == false) return;
    _isShooting = true;
    final CameraMode mode = ref.read(cameraModeProvider);
    final bool isFront =
        mode == CameraMode.idCard &&
        ref.read(idScanSidesProvider) == IdScanSides.both &&
        !_idCardFlipped;
    final bool isRetake = ref.read(scanSessionProvider).retakeId != null;
    try {
      if (mode == CameraMode.signature && !isRetake) {
        await _shootSignature();
        return;
      }
      // Again, because an older scan may have been thrown away in between.
      ref
          .read(scanSessionProvider.notifier)
          .startIn(widget.folderId, addTo: widget.addTo);
      final String? id = await ref
          .read(liveCameraProvider.notifier)
          .takePhoto();
      if (id == null || !mounted) return;
      if (mode == CameraMode.idCard) {
        setState(() => _idCardFlipped = isFront && !isRetake);
        if (isFront && !isRetake) {
          _frontId = id;
          return;
        }
        final String? front = _frontId;
        _frontId = null;
        if (front != null && !isRetake) {
          await _joinCard(front, id);
          return;
        }
      }
      if (mode == CameraMode.idCard) {
        await ref.read(captureModesProvider).cropToCard(id);
        if (!mounted) return;
      }
      if (mode == CameraMode.book && !isRetake) {
        await _splitBook(id);
        if (!mounted) return;
      }
      if (!await _needsAdjust(id, mode)) {
        if (isRetake && mounted) context.go(AppRoutes.reviewScan);
        return;
      }
      if (mounted && ModalRoute.of(context)?.isCurrent != false) {
        unawaited(context.push(AppRoutes.adjust));
      }
    } on AppException catch (e) {
      if (mounted) _showFailure(userMessage(e.failure));
    } finally {
      _isShooting = false;
    }
  }

  /// By hand the corners are always shown. Automatic photos only stop for a
  /// page whose edges are not clear; otherwise the camera stays open.
  Future<bool> _needsAdjust(String id, CameraMode mode) async {
    if (!ref.read(cameraSettingsProvider).takesPhotos) {
      return ref.read(scanSessionProvider).showCropAfterCapture;
    }
    final bool isCropped =
        mode == CameraMode.document || mode == CameraMode.ocrText;
    if (!isCropped || !ref.read(cameraSettingsProvider).autoCrop) return false;
    setState(() => _isChecking = true);
    final bool isSure = await ref.read(pageChecksProvider).isSure(id);
    if (!mounted) return false;
    setState(() => _isChecking = false);
    return !isSure &&
        ref.read(scanSessionProvider).pages.any((p) => p.id == id);
  }

  Future<void> _joinCard(String front, String back) async {
    final bool joined = await _busy(
      'Putting both sides on one page...',
      ref.read(captureModesProvider).joinCard(front, back),
    );
    if (!mounted) return;
    ref.read(guideProvider.notifier).markDone(HomeCard.idCard);
    if (!joined) {
      showAppSnackbar(
        context: context,
        message:
            'The card was not found clearly. Both sides are kept as two pages',
      );
    }
    context.go(AppRoutes.reviewScan);
  }

  Future<void> _splitBook(String id) async {
    switch (ref.read(bookScanTypeProvider)) {
      case BookScanType.singlePage || BookScanType.flattenCurved:
        return;
      case BookScanType.twoPages:
        await _busy(
          'Separating the pages...',
          ref.read(captureModesProvider).splitBook(id),
        );
        if (mounted) {
          ref.read(guideProvider.notifier).markDone(HomeCard.book);
        }
    }
  }

  /// Runs [work] behind a dialog that cannot be closed.
  Future<T> _busy<T>(String label, Future<T> work) async {
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    final DialogRoute<void> dialog = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AppDialog(
          title: label,
          content: const LinearProgressIndicator(),
        ),
      ),
    );
    navigator.push(dialog).ignore();
    try {
      return await work;
    } finally {
      if (dialog.isActive) navigator.removeRoute(dialog);
    }
  }

  /// The ink goes to Downloads as a picture without background; the photo is
  /// not kept.
  Future<void> _shootSignature() async {
    final String? path = await ref
        .read(liveCameraProvider.notifier)
        .takeLoosePhoto();
    if (path == null || !mounted) return;
    final ExportResult? saved = await _busy(
      'Cutting out the signature...',
      _saveSignature(path),
    );
    if (!mounted) return;
    if (saved == null) {
      showAppSnackbar(
        context: context,
        message:
            'No signature found. Write with a dark pen on white paper and try '
            'again',
      );
      return;
    }
    ref.read(guideProvider.notifier).markDone(HomeCard.signature);
    ref
        .read(exportControllerProvider.notifier)
        .freezeState(ExportSuccess(saved));
    unawaited(context.push(AppRoutes.exportSuccess));
  }

  Future<ExportResult?> _saveSignature(String photo) async {
    try {
      final Uint8List? png = await ref
          .read(captureModesProvider)
          .signature(photo);
      if (png == null) return null;
      return await ref
          .read(exportControllerProvider.notifier)
          .saveSignature(png);
    } on ScanException {
      return null;
    } finally {
      await ref.read(liveCameraProvider.notifier).dropLoosePhoto(photo);
    }
  }

  /// Adds pictures from the phone's gallery to this scan.
  Future<void> _addFromGallery() async {
    final DeviceFiles? device = ref.read(deviceFilesProvider);
    if (device == null) {
      showStubNotice(context, StubKind.galleryPicker, 'Gallery import');
      return;
    }
    if (_isShooting) return;
    _isShooting = true;
    try {
      final bool added = await addPicturesToScan(context, ref);
      if (added && mounted) context.go(AppRoutes.reviewScan);
    } finally {
      _isShooting = false;
    }
  }

  /// Lets the phone's own camera app take the page.
  Future<void> _usePhoneCamera() async {
    _wasPhoneCameraUsed = true;
    final bool isRetake = ref.read(scanSessionProvider).retakeId != null;
    if (!isRetake) {
      await offerUnfinishedScan(context, ref);
      // The next screen needs a moment to come up.
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent != true) {
        // The question or the older scan is in front. Asked again after it.
        _wasPhoneCameraUsed = false;
        return;
      }
    }
    String? problem;
    bool taken = false;
    try {
      taken = await ref.read(liveCameraProvider.notifier).takeWithPhoneCamera();
    } on DeviceFilesException catch (e) {
      problem = deviceFilesMessage(e.problem);
    } on AppException catch (e) {
      problem = userMessage(e.failure).title;
    }
    if (!mounted) return;
    if (problem != null) showAppSnackbar(context: context, message: problem);
    if (!taken) {
      _leave();
    } else if (!isRetake &&
        ref.read(scanSessionProvider).showCropAfterCapture) {
      unawaited(context.push(AppRoutes.adjust));
    } else {
      context.go(AppRoutes.reviewScan);
    }
  }

  void _leave() {
    final ScanSessionState session = ref.read(scanSessionProvider);
    // Pages already taken are never left behind unseen.
    if (ref.read(scanCameraProvider) != null && session.pages.isNotEmpty) {
      ref.read(scanSessionProvider.notifier).cancelRetake();
      context.go(AppRoutes.reviewScan);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Widget _problemView(CameraProblem problem) {
    final (String title, String text) = switch (problem) {
      CameraProblem.noCamera => (
        'No camera found',
        'This device has no camera. You can import images instead.',
      ),
      CameraProblem.inUse => (
        'Camera is in use',
        'Another app is using the camera. Close it, then try again.',
      ),
      CameraProblem.blocked => (
        'Camera is switched off',
        'The camera is switched off on this phone. Turn it on in the phone settings.',
      ),
      CameraProblem.failed => (
        'Camera did not start',
        'Try again. If it still does not start, restart the phone.',
      ),
    };
    return ColoredBox(
      color: Colors.black,
      child: EmptyState(
        primaryIcon: Symbols.no_photography_rounded,
        title: title,
        description: text,
        showScanHints: false,
        footerText: null,
        action: PrimaryButton(
          label: problem == CameraProblem.noCamera ? 'Import' : 'Try again',
          onPressed: () => problem == CameraProblem.noCamera
              ? AddDocumentSheet.show(context, folderId: widget.folderId)
              : unawaited(ref.read(liveCameraProvider.notifier).start()),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(scanCameraProvider) != null) {
        ref
            .read(scanSessionProvider.notifier)
            .startIn(widget.folderId, addTo: widget.addTo);
      }
      final PermissionsNotifier permissions = ref.read(
        permissionsProvider.notifier,
      );
      if (!permissions.isLive) {
        _applyInitialParams();
        return;
      }
      _paramsPending = true;
      unawaited(_askForCamera(permissions.ensureCamera));
    });
  }

  /// Runs [ask], then opens the camera as requested once access is allowed.
  Future<void> _askForCamera(Future<AppFailure?> Function() ask) async {
    final AppFailure? failure = await ask();
    if (!mounted) return;
    if (failure != null) _showFailure(userMessage(failure));
    _applyPendingParams();
  }

  void _applyPendingParams() {
    if (!_paramsPending || !ref.read(permissionsProvider).isCameraGranted) {
      return;
    }
    _paramsPending = false;
    _applyInitialParams();
  }

  void _showFailure(FailureMessage message) => showAppSnackbar(
    context: context,
    message: '${message.title}: ${message.body}',
  );

  Future<void> _openPhoneSettings() async {
    final bool opened = await ref
        .read(permissionsProvider.notifier)
        .openSettings();
    if (!opened && mounted) {
      _showFailure(FailureMessages.permissionPermanentlyDenied);
    }
  }

  @override
  void didUpdateWidget(covariant CameraScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode ||
        oldWidget.initialPanel != widget.initialPanel ||
        oldWidget.initialDialog != widget.initialDialog ||
        oldWidget.initialFlash != widget.initialFlash ||
        oldWidget.initialQrType != widget.initialQrType) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_showingQrModal && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        _applyInitialParams();
      });
    }
  }

  void _applyInitialParams() {
    if (widget.initialMode != null) {
      final mode = CameraMode.values.firstWhere(
        (m) => m.name.toLowerCase() == widget.initialMode!.toLowerCase(),
        orElse: () => CameraMode.document,
      );
      ref.read(cameraModeProvider.notifier).setMode(mode);
    }
    if (widget.initialFlash != null) {
      final f = widget.initialFlash!.toLowerCase();
      if (f == 'auto') {
        ref.read(flashModeProvider.notifier).setMode(FlashMode.auto);
      } else if (f == 'on') {
        ref.read(flashModeProvider.notifier).setMode(FlashMode.on);
      } else if (f == 'off') {
        ref.read(flashModeProvider.notifier).setMode(FlashMode.off);
      }
    }
    if (widget.initialPanel == 'settings') {
      setState(() => _isSettingsOpen = true);
    } else if (widget.initialPanel == 'quality') {
      ScanQualitySheet.show(
        context,
        initialQuality: ref.read(cameraSettingsProvider).scanQuality,
        onSelected: ref.read(cameraSettingsProvider.notifier).setScanQuality,
      );
    }
    if (widget.initialDialog != null) {
      final d = widget.initialDialog!.toLowerCase();
      if (d == 'idcard' || d == 'id_card') {
        _openDialogForMode(CameraMode.idCard);
      } else if (d == 'book') {
        _openDialogForMode(CameraMode.book);
      } else if (d == 'photo') {
        _openDialogForMode(CameraMode.photo);
      } else if (d == 'ocr' || d == 'ocrtext' || d == 'ocr_text') {
        _openDialogForMode(CameraMode.ocrText);
      }
    }
    if (widget.initialQrType != null) {
      final List<String> payloads = ref.read(qrScannerPayloadsProvider);
      if (payloads.isNotEmpty) {
        final int idx =
            switch (widget.initialQrType) {
              'url' => 0,
              'wifi' => 1,
              'contact' => 2,
              'text' => 3,
              _ => 0,
            } %
            payloads.length;
        _showingQrModal = true;
        QrResultSheet.show(
          context,
          payload: parseQrPayload(payloads[idx]),
        ).whenComplete(() {
          if (mounted) {
            _showingQrModal = false;
          }
        });
      }
    }
  }

  void _openDialogForMode(CameraMode mode) {
    switch (mode) {
      case CameraMode.idCard:
        IdCardModeDialog.show(
          context,
          currentSides: ref.read(idScanSidesProvider),
          onSelected: ref.read(idScanSidesProvider.notifier).setSides,
        );
        break;
      case CameraMode.book:
        BookModeDialog.show(
          context,
          currentType: ref.read(bookScanTypeProvider),
          onSelected: (BookScanType type) {
            if (type == BookScanType.flattenCurved &&
                ref.read(scanDraftStoreProvider) != null) {
              showStubNotice(
                context,
                StubKind.nativeFeature,
                'Flattening curved pages',
              );
              return;
            }
            ref.read(bookScanTypeProvider.notifier).setType(type);
          },
        );
        break;
      case CameraMode.photo:
        final photoState = ref.read(photoSizeProvider);
        PhotoSizeDialog.show(
          context,
          initialSelectedSize: photoState.selectedSize,
          initialSizes: photoState.sizes,
          onSizeSelected: ref.read(photoSizeProvider.notifier).selectSize,
          onSizesUpdated: ref.read(photoSizeProvider.notifier).setSizes,
        );
        break;
      case CameraMode.ocrText:
        OcrModeDialog.show(context);
        break;
      default:
        break;
    }
  }

  void _onModeSelected(CameraMode mode) {
    ref.read(cameraModeProvider.notifier).setMode(mode);
    _frontId = null;
    setState(() => _idCardFlipped = false);
    _openDialogForMode(mode);
  }

  void _onShutterTap() {
    final mode = ref.read(cameraModeProvider);
    final idSides = ref.read(idScanSidesProvider);

    if (mode == CameraMode.qrScanner) {
      final List<String> payloads = ref.read(qrScannerPayloadsProvider);
      if (payloads.isEmpty) {
        showStubNotice(context, StubKind.nativeFeature, 'QR scanning');
        return;
      }
      final String raw = payloads[_qrMockIndex % payloads.length];
      _qrMockIndex++;
      ref.read(qrHistoryProvider.notifier).add(raw);
      QrResultSheet.show(context, payload: parseQrPayload(raw));
      return;
    }

    if (ref.read(scanCameraProvider) == null &&
        mode == CameraMode.idCard &&
        idSides == IdScanSides.both &&
        !_idCardFlipped) {
      setState(() => _idCardFlipped = true);
      return;
    }

    if (ref.read(scanCameraProvider) != null) {
      unawaited(_shoot());
      return;
    }

    // Add a placeholder captured page in empty/in-memory mode & navigate to Adjust
    ref.read(scanSessionProvider.notifier).capturePlaceholderPage();
    context.push(AppRoutes.adjust);
  }

  CameraFlashMode _mapFlashMode(FlashMode mode) {
    switch (mode) {
      case FlashMode.off:
        return CameraFlashMode.off;
      case FlashMode.on:
        return CameraFlashMode.on;
      case FlashMode.auto:
        return CameraFlashMode.auto;
    }
  }

  @override
  Widget build(BuildContext context) {
    final PermissionsState perms = ref.watch(permissionsProvider);
    final PermissionsNotifier permissions = ref.read(
      permissionsProvider.notifier,
    );
    final bool live = permissions.isLive;
    // Access can also be allowed in the phone settings while this is open.
    ref.listen<PermissionsState>(permissionsProvider, (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _applyPendingParams();
        _updateCamera();
      });
    });
    if (perms.isCameraDenied) {
      return Scaffold(
        appBar: BackTitleBar(
          title: 'Camera',
          onBack: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        body: PermissionDeniedView(
          permission: AppPermissionType.camera,
          permanentlyDenied: perms.isCameraPermanentlyDenied,
          onAllowPressed: () => live
              ? unawaited(_askForCamera(permissions.requestCamera))
              : permissions.grantCamera(),
          onOpenSettings: live ? _openPhoneSettings : null,
          onImportGallery: () => AddDocumentSheet.show(context, folderId: widget.folderId),
        ),
      );
    }

    if (live && !perms.isCameraGranted) {
      // Waiting for the phone's answer: never show the camera without it.
      return const Scaffold(backgroundColor: Colors.black);
    }

    final mode = ref.watch(cameraModeProvider);
    final flash = ref.watch(flashModeProvider);
    final settings = ref.watch(cameraSettingsProvider);
    final bookScanType = ref.watch(bookScanTypeProvider);
    final idScanSides = ref.watch(idScanSidesProvider);
    final bool hasCamera = ref.watch(scanCameraProvider) != null;
    // Everything but the outline itself, which draws itself.
    final (
      :CameraProblem? problem,
      :bool hasOutline,
      :String hint,
      :bool isBusy,
      :bool canSwitch,
      :bool hasFlash,
      :CameraLevelEvent level,
    ) = !hasCamera
        ? _noLive
        : ref.watch(
            liveCameraProvider.select(
              (LiveCameraState s) => (
                problem: s.problem,
                hasOutline: s.outline.corners != null,
                hint: mode == CameraMode.photo
                    ? 'Tap to capture'
                    : mode == CameraMode.signature
                    ? 'Sign on white paper, then tap to capture'
                    : liveHint(
                        hasOutline: s.outline.corners != null,
                        steady: s.outline.steady,
                        seconds: settings.autoCaptureSeconds,
                        isAuto: settings.takesPhotos,
                        isCapturing: s.isCapturing,
                        isTaken: s.outline.isTaken,
                      ),
                isBusy: s.isCapturing,
                canSwitch: s.layout?.canSwitch ?? false,
                hasFlash: s.layout?.hasFlash ?? false,
                level: s.level,
              ),
            ),
          );
    final int pageCount = hasCamera
        ? ref.watch(
            scanSessionProvider.select((ScanSessionState s) => s.pageCount),
          )
        : 0;
    if (hasCamera) {
      ref.watch(pageProcessorProvider);
      ref.listen<TrackedOutline>(
        liveCameraProvider.select((LiveCameraState s) => s.outline),
        (_, TrackedOutline now) {
          if (!now.isReady) return;
          if (_isSettingsOpen || ModalRoute.of(context)?.isCurrent == false) {
            ref.read(liveCameraProvider.notifier).postpone();
          } else {
            unawaited(_shoot());
          }
        },
      );
      ref.listen<bool>(
        settingsProvider.select((s) => s.volumeButtonsCapture),
        (_, bool on) => ref.read(liveCameraProvider.notifier).useVolumeKeys(on),
      );
    }
    final EdgeInsets inset = MediaQuery.paddingOf(context);

    final Widget screen = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Theme(
        data: AppTheme.camera,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // 1. Viewfinder Layer
              Padding(
                // From the top bar down to the modes.
                padding: EdgeInsets.only(
                  top: inset.top + 56,
                  bottom: inset.bottom + CameraBottomControls.height,
                ),
                child: CameraViewfinder(
                  isLive: hasCamera,
                  hasOutline: hasOutline,
                  liveHint: _isChecking ? 'Checking the corners' : hint,
                  isAuto: settings.takesPhotos,
                  level: level,
                  mode: mode,
                  gridEnabled: settings.gridEnabled,
                  spiritLevel: settings.spiritLevel,
                  bookScanType: bookScanType,
                  idScanSides: idScanSides,
                  idCardFlipped: _idCardFlipped,
                ),
              ),
              if (problem != null) _problemView(problem),

              // 2. Top Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CameraTopBar(
                  flashMode: _mapFlashMode(flash),
                  isGridEnabled: settings.gridEnabled,
                  isSettingsOpen: _isSettingsOpen,
                  onBack: _leave,
                  extra: <Widget>[
                    if (mode == CameraMode.qrScanner)
                      IconCircleButton(
                        icon: const Icon(Symbols.history_rounded),
                        iconColor: Colors.white,
                        tooltip: 'Scan History',
                        onPressed: () => context.push(AppRoutes.qrHistory),
                      ),
                    if (mode == CameraMode.signature)
                      IconCircleButton(
                        icon: const Icon(Symbols.add_rounded),
                        iconColor: Colors.white,
                        tooltip: 'More options',
                        onPressed: () => showStubNotice(
                          context,
                          StubKind.nativeFeature,
                          '${mode.label} options',
                          plural: true,
                        ),
                      ),
                    // The last page has taken its place below.
                    if (pageCount > 0)
                      IconCircleButton(
                        icon: const Icon(Symbols.photo_library_rounded),
                        iconColor: Colors.white,
                        tooltip: 'Gallery',
                        onPressed: _addFromGallery,
                      ),
                  ],
                  onFlashCycle: hasCamera && !hasFlash
                      ? null
                      : () => ref.read(flashModeProvider.notifier).cycle(),
                  onGridToggle: () {
                    ref.read(cameraSettingsProvider.notifier).toggleGrid();
                  },
                  showFlip: !hasCamera || canSwitch,
                  onFlipCamera: () {
                    if (hasCamera) {
                      unawaited(
                        ref.read(liveCameraProvider.notifier).switchLens(),
                      );
                      return;
                    }
                    showStubNotice(
                      context,
                      StubKind.nativeFeature,
                      'Camera switch',
                      preview: true,
                    );
                  },
                  onSettingsTap: () {
                    setState(() => _isSettingsOpen = !_isSettingsOpen);
                  },
                ),
              ),

              // 3. Bottom Controls Layer
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: CameraBottomControls(
                  selectedMode: mode,
                  isAuto: settings.takesPhotos,
                  onAutoTap: () => ref
                      .read(cameraSettingsProvider.notifier)
                      .setAuto(!settings.takesPhotos),
                  lastPage: pageCount > 0
                      ? LastPageButton(onTap: _leave)
                      : null,
                  isBusy: isBusy || _isChecking,
                  onModeSelected: _onModeSelected,
                  onShutterTap: _onShutterTap,
                  onGalleryTap: _addFromGallery,
                ),
              ),

              // 4. Settings Panel Overlay
              if (_isSettingsOpen)
                Positioned(
                  top: 56 + MediaQuery.paddingOf(context).top,
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: CameraSettingsPanel(
                    onClose: () => setState(() => _isSettingsOpen = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!hasCamera) return screen;
    return PopScope(
      canPop: pageCount == 0,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _leave();
      },
      child: PortraitLock(child: screen),
    );
  }
}

const ({
  CameraProblem? problem,
  bool hasOutline,
  String hint,
  bool isBusy,
  bool canSwitch,
  bool hasFlash,
  CameraLevelEvent level,
})
_noLive = (
  problem: null,
  hasOutline: false,
  hint: '',
  isBusy: false,
  canSwitch: false,
  hasFlash: true,
  level: CameraLevelEvent(0, 0),
);
