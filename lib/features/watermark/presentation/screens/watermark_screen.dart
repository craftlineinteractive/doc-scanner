import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../application/watermark_providers.dart';
import '../../domain/page_number_spec.dart';
import '../../domain/watermark_spec.dart';
import '../widgets/page_number_controls_card.dart';
import '../widgets/watermark_controls_card.dart';
import '../widgets/watermark_overlay.dart';

/// Live watermark and page numbering editor for any document.
class WatermarkScreen extends ConsumerStatefulWidget {
  const WatermarkScreen({
    super.key,
    this.docId = 'doc_saved_5',
    this.initialPage = 0,
    this.pageCount = 5,
    this.initialState,
  });

  final String docId;
  final int initialPage;
  final int pageCount;
  final String? initialState;

  @override
  ConsumerState<WatermarkScreen> createState() => _WatermarkScreenState();
}

class _WatermarkScreenState extends ConsumerState<WatermarkScreen> {
  late WatermarkSpec _draftWatermark;
  late PageNumberSpec _draftPageNumbers;
  late int _previewPage;
  late final TextEditingController _textController;
  late final TextEditingController _startController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _startController = TextEditingController();
    _loadInitialState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialState == 'removeDialog' && mounted) {
        _confirmRemoveWatermark();
      }
    });
  }

  @override
  void didUpdateWidget(covariant WatermarkScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.docId != widget.docId ||
        oldWidget.initialState != widget.initialState) {
      _loadInitialState();
      if (widget.initialState == 'removeDialog') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _confirmRemoveWatermark();
        });
      }
    }
  }

  void _loadInitialState() {
    final WatermarkSpec? existingWm = ref.read(watermarkProvider)[widget.docId];
    final PageNumberSpec? existingPn = ref.read(
      pageNumbersProvider,
    )[widget.docId];
    _previewPage = widget.initialPage;

    if (widget.initialState == 'tiledNumbers') {
      _draftWatermark = WatermarkSpec(
        enabled: true,
        text: 'CONFIDENTIAL',
        tiled: true,
        targetPageIndex: widget.initialPage,
      );
      _draftPageNumbers = const PageNumberSpec(
        enabled: true,
        format: PageNumberFormat.labelledOfTotal,
        position: PageNumberPosition.bottomCenter,
      );
      _previewPage = 2.clamp(0, widget.pageCount - 1);
    } else if (widget.initialState == 'invalidText') {
      _draftWatermark = WatermarkSpec(
        enabled: true,
        text: '',
        targetPageIndex: widget.initialPage,
      );
      _draftPageNumbers = const PageNumberSpec(enabled: false);
    } else if (widget.initialState == 'invalidStart') {
      _draftWatermark = const WatermarkSpec(enabled: false);
      _draftPageNumbers = const PageNumberSpec(enabled: true, startNumber: 0);
      _startController.text = '0';
    } else {
      _draftWatermark = (existingWm ?? const WatermarkSpec(enabled: true))
          .copyWith(targetPageIndex: widget.initialPage);
      _draftPageNumbers = existingPn ?? const PageNumberSpec(enabled: false);
    }

    _textController.text = _draftWatermark.text;
    if (widget.initialState != 'invalidStart') {
      _startController.text = _draftPageNumbers.startNumber.toString();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _startController.dispose();
    super.dispose();
  }

  void _resetDraft() {
    setState(() {
      _draftWatermark = WatermarkSpec(
        enabled: true,
        targetPageIndex: widget.initialPage,
      );
      _draftPageNumbers = const PageNumberSpec(enabled: false);
      _textController.text = _draftWatermark.text;
      _startController.text = _draftPageNumbers.startNumber.toString();
    });
  }

  Future<void> _confirmRemoveWatermark() async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Remove watermark?',
      message: 'This will remove the watermark from the document.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (confirmed == true && mounted) {
      final WatermarkSpec? prevWm = ref.read(watermarkProvider)[widget.docId];
      ref.read(watermarkProvider.notifier).setForDocument(widget.docId, null);
      setState(
        () => _draftWatermark = _draftWatermark.copyWith(enabled: false),
      );
      showAppSnackbar(
        context: context,
        message: 'Watermark removed',
        onUndo: prevWm == null
            ? null
            : () => ref
                  .read(watermarkProvider.notifier)
                  .setForDocument(widget.docId, prevWm),
      );
    }
  }

  void _apply() {
    final WatermarkNotifier wmNotifier = ref.read(watermarkProvider.notifier);
    final PageNumbersNotifier pnNotifier = ref.read(
      pageNumbersProvider.notifier,
    );
    final WatermarkSpec? prevWm = wmNotifier.forDocument(widget.docId);
    final PageNumberSpec? prevPn = pnNotifier.forDocument(widget.docId);

    wmNotifier.setForDocument(
      widget.docId,
      _draftWatermark.enabled
          ? _draftWatermark.copyWith(targetPageIndex: _previewPage)
          : null,
    );
    pnNotifier.setForDocument(
      widget.docId,
      _draftPageNumbers.enabled ? _draftPageNumbers : null,
    );

    final String msg;
    if (_draftWatermark.enabled && _draftPageNumbers.enabled) {
      msg = 'Watermark and page numbers applied';
    } else if (_draftWatermark.enabled) {
      final int count = _draftWatermark.scope == WatermarkScope.allPages
          ? widget.pageCount
          : 1;
      msg = 'Watermark applied to $count ${count == 1 ? 'page' : 'pages'}';
    } else if (_draftPageNumbers.enabled) {
      msg = 'Page numbers added';
    } else {
      msg = 'Watermark and page numbers removed';
    }

    showAppSnackbar(
      context: context,
      message: msg,
      onUndo: () {
        wmNotifier.setForDocument(widget.docId, prevWm);
        pnNotifier.setForDocument(widget.docId, prevPn);
      },
    );

    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(AppRoutes.home);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAppliedWm =
        ref.watch(watermarkProvider)[widget.docId] != null ||
        widget.initialState == 'applied' ||
        widget.initialState == 'removeDialog';
    final bool hasAppliedBefore =
        hasAppliedWm || ref.watch(pageNumbersProvider)[widget.docId] != null;

    final String? wmError = _draftWatermark.enabled
        ? validateWatermarkText(_textController.text)
        : null;
    final String? pnError = _draftPageNumbers.enabled
        ? validateStartNumber(_startController.text)
        : null;

    final bool anyEnabled =
        _draftWatermark.enabled || _draftPageNumbers.enabled;
    final bool canApply =
        wmError == null && pnError == null && (anyEnabled || hasAppliedBefore);

    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: 'Watermark',
        actions: <Widget>[
          TextActionButton(label: 'Reset', onPressed: _resetDraft),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              color: docColors.surfaceSubdued,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: AspectRatio(
                      aspectRatio: 0.707,
                      child: ClipRRect(
                        borderRadius: AppRadii.roundedSm,
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            const MockDocumentPage(
                              variant: MockDocumentVariant.invoice,
                              aspectRatio: 0.707,
                              backgroundColor: AnnotationPalette.paperWhite,
                            ),
                            CustomPaint(
                              painter: WatermarkOverlayPainter(
                                spec: _draftWatermark,
                                pageIndex: _previewPage,
                              ),
                            ),
                            CustomPaint(
                              painter: PageNumberOverlayPainter(
                                spec: _draftPageNumbers,
                                pageIndex: _previewPage,
                                totalPages: widget.pageCount,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.pageCount > 1) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          icon: const Icon(Symbols.chevron_left_rounded),
                          tooltip: 'Previous page',
                          onPressed: _previewPage > 0
                              ? () => setState(() => _previewPage--)
                              : null,
                        ),
                        Text(
                          'Page ${_previewPage + 1} of ${widget.pageCount}',
                          style: AppTypography.labelSm.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Symbols.chevron_right_rounded),
                          tooltip: 'Next page',
                          onPressed: _previewPage < widget.pageCount - 1
                              ? () => setState(() => _previewPage++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.md,
                  AppSpacing.screenMargin,
                  AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  children: <Widget>[
                    WatermarkControlsCard(
                      spec: _draftWatermark,
                      textController: _textController,
                      textError: wmError,
                      hasAppliedWatermark: hasAppliedWm,
                      onChanged: (WatermarkSpec next) =>
                          setState(() => _draftWatermark = next),
                      onRemoveApplied: _confirmRemoveWatermark,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PageNumberControlsCard(
                      spec: _draftPageNumbers,
                      startController: _startController,
                      startError: pnError,
                      onChanged: (PageNumberSpec next) =>
                          setState(() => _draftPageNumbers = next),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.md,
                AppSpacing.screenMargin,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: docColors.hairline)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SecondaryButton(
                      label: 'Cancel',
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.home),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Apply',
                      onPressed: canApply ? _apply : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
