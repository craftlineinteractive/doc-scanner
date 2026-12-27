import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/scan_engine/domain/crop/corner_editor.dart';
import '../../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../../core/scan_engine/domain/scan_failure.dart';
import '../../../../core/scan_engine/domain/scan_failure_message.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/widgets/feedback/app_error_view.dart';
import '../../application/page_photo_provider.dart';
import '../../domain/page_photo.dart';
import '../../domain/scan_page.dart';
import 'photo_crop_canvas.dart';

/// What the Adjust screen needs to know about the photo being cropped.
class PhotoAdjustController extends ChangeNotifier {
  CornerEditor? _editor;
  bool _sure = true;
  bool _disposed = false;

  /// Corners on screen, or `null` until the photo is open.
  List<PagePoint>? get corners => _editor?.corners;

  /// The page was not found for certain, and nobody has set it yet.
  bool get shouldCheck => _editor != null && !_sure;

  void showFull() {
    _editor?.resetToFull();
    _changed();
  }

  void _opened(CornerEditor editor, {required bool sure}) {
    _editor = editor;
    _sure = sure;
    _changed();
  }

  void _edited() {
    _sure = true;
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Opens the photo of a page and lets the user set its corners.
class PhotoAdjustView extends ConsumerStatefulWidget {
  const PhotoAdjustView({
    super.key,
    required this.page,
    required this.photo,
    required this.controller,
    required this.onCornersChanged,
  });

  final ScanPage page;
  final PagePhoto photo;
  final PhotoAdjustController controller;
  final ValueChanged<List<PagePoint>> onCornersChanged;

  @override
  ConsumerState<PhotoAdjustView> createState() => _PhotoAdjustViewState();
}

class _PhotoAdjustViewState extends ConsumerState<PhotoAdjustView> {
  ui.Image? _image;
  CornerEditor? _editor;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<OpenedPhoto>>(
      openedPhotoProvider(widget.photo.path),
      (_, AsyncValue<OpenedPhoto> next) {
        final OpenedPhoto? opened = next.value;
        if (opened != null && _image == null) _show(opened);
      },
      fireImmediately: true,
    );
  }

  Future<void> _show(OpenedPhoto opened) async {
    final ui.Image image;
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(opened.preview.jpeg);
      image = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Exception {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted || _image != null) {
      image.dispose();
      return;
    }
    final CornerEditor editor = CornerEditor(
      width: opened.preview.sourceWidth.toDouble(),
      height: opened.preview.sourceHeight.toDouble(),
      automatic: opened.edges.corners,
      start: widget.photo.corners,
    );
    setState(() {
      _image = image;
      _editor = editor;
    });
    widget.controller._opened(
      editor,
      sure: widget.photo.corners != null || opened.edges.isSure,
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<OpenedPhoto> state = ref.watch(
      openedPhotoProvider(widget.photo.path),
    );
    if (_failed || state.hasError) {
      final Object? error = state.error;
      // The space above the controls is low on small phones.
      return SingleChildScrollView(
        child: AppErrorView.fromFailure(
          error is ScanException
              ? appFailureFor(error.failure)
              : const AppFailure.unknown(),
          onRetry: () {
            setState(() => _failed = false);
            ref.invalidate(openedPhotoProvider(widget.photo.path));
          },
        ),
      );
    }
    final ui.Image? image = _image;
    final CornerEditor? editor = _editor;
    if (image == null || editor == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) => PhotoCropCanvas(
        image: image,
        editor: editor,
        quarterTurns: widget.page.rotationQuarterTurns,
        onChanged: () {
          widget.controller._edited();
          widget.onCornersChanged(editor.corners);
        },
      ),
    );
  }
}
