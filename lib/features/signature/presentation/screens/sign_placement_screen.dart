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
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/segmented_pill.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../annotation/application/page_annotations_provider.dart';
import '../../../annotation/domain/annotation.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../../annotation/domain/normalized_point.dart';
import '../../application/saved_signatures_provider.dart';
import '../../domain/saved_signature.dart';
import '../sheets/signature_pad_sheet.dart';
import '../widgets/sign_placement_overlay.dart';
import '../widgets/signature_strokes_painter.dart';

/// Fullscreen screen for positioning and sizing a signature onto document pages.
class SignPlacementScreen extends ConsumerStatefulWidget {
  const SignPlacementScreen({
    super.key,
    this.docId = 'doc_saved_5',
    this.pageIndex = 0,
    this.pageCount = 5,
    this.initialState,
  });

  final String docId;
  final int pageIndex;
  final int pageCount;
  final String? initialState;

  @override
  ConsumerState<SignPlacementScreen> createState() =>
      _SignPlacementScreenState();
}

class _SignPlacementScreenState extends ConsumerState<SignPlacementScreen> {
  SavedSignature? _selectedSignature;
  NormalizedPoint _center = const NormalizedPoint(0.65, 0.76);
  double _widthNorm = 0.34;
  SignatureTargetMode _targetMode = SignatureTargetMode.thisPage;
  int _placeSeed = 1;

  @override
  void initState() {
    super.initState();
    _syncDefaults();
  }

  @override
  void didUpdateWidget(covariant SignPlacementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState) {
      _syncDefaults();
    }
  }

  void _syncDefaults() {
    final List<SavedSignature> saved = ref.read(savedSignaturesProvider).items;
    _selectedSignature = saved.isNotEmpty ? saved.first : null;
    if (widget.initialState == 'allPagesEdge') {
      _targetMode = SignatureTargetMode.allPages;
      _center = const NormalizedPoint(0.76, 0.84);
      _widthNorm = 0.36;
    } else {
      _targetMode = SignatureTargetMode.thisPage;
      _center = const NormalizedPoint(0.65, 0.76);
      _widthNorm = 0.34;
    }
  }

  Future<void> _createNewSignature() async {
    final SavedSignature? created = await SignaturePadSheet.show(context);
    if (created != null && mounted) {
      setState(() => _selectedSignature = created);
    }
  }

  void _placeSignature() {
    final SavedSignature? sig = _selectedSignature;
    if (sig == null) return;
    final List<int> targets = resolveTargetPages(
      _targetMode,
      widget.pageIndex,
      widget.pageCount,
    );
    final PageAnnotationsNotifier notifier = ref.read(
      pageAnnotationsProvider.notifier,
    );
    final PageAnnotationUndoSnapshot snapshot = notifier.appendToPages(
      widget.docId,
      targets,
      (int p) {
        _placeSeed++;
        return SignatureAnnotation(
          id: 'sig_ann_${_placeSeed}_$p',
          signatureId: sig.id,
          center: _center,
          widthNorm: _widthNorm,
          aspectRatio: sig.aspectRatio,
        );
      },
    );
    final int count = targets.length;
    showAppSnackbar(
      context: context,
      message: 'Signature added to $count ${count == 1 ? 'page' : 'pages'}',
      onUndo: () => notifier.restoreSnapshot(snapshot),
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
    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);
    final List<SavedSignature> chips = <SavedSignature>[
      ...sigState.items,
      if (_selectedSignature != null &&
          !sigState.items.any((s) => s.id == _selectedSignature!.id))
        _selectedSignature!,
    ];

    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Place Signature'),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  child: AspectRatio(
                    aspectRatio: 0.707,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const MockDocumentPage(
                          variant: MockDocumentVariant.contract,
                          aspectRatio: 0.707,
                          backgroundColor: AnnotationPalette.paperWhite,
                        ),
                        if (_selectedSignature != null)
                          SignPlacementOverlay(
                            signature: _selectedSignature!,
                            center: _center,
                            widthNorm: _widthNorm,
                            pageAspect: 0.707,
                            onChanged: (NormalizedPoint c, double w) {
                              setState(() {
                                _center = c;
                                _widthNorm = w;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    height: 50,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: chips.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.sm),
                      itemBuilder: (BuildContext context, int index) {
                        if (index == chips.length) {
                          return ActionChip(
                            avatar: const Icon(Symbols.add_rounded, size: 18),
                            label: const Text('New'),
                            onPressed: _createNewSignature,
                          );
                        }
                        final SavedSignature item = chips[index];
                        final bool selected = _selectedSignature?.id == item.id;
                        return Semantics(
                          button: true,
                          selected: selected,
                          label: item.name,
                          child: ChoiceChip(
                            selected: selected,
                            showCheckmark: false,
                            avatar: SizedBox(
                              width: 28,
                              height: 18,
                              child: CustomPaint(
                                painter: SignatureStrokesPainter(
                                  strokes: item.strokes,
                                  colorKey: item.colorKey,
                                  widthNorm: item.widthNorm,
                                ),
                              ),
                            ),
                            label: Text(
                              item.name,
                              style: AppTypography.labelSm.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            selectedColor: docColors.primaryTint,
                            side: BorderSide(
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : docColors.hairline,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadii.roundedPill,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedSignature = item),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedPill<SignatureTargetMode>(
                    expandItems: true,
                    items: SignatureTargetMode.values,
                    selectedItem: _targetMode,
                    itemLabels: <SignatureTargetMode, String>{
                      for (final SignatureTargetMode mode
                          in SignatureTargetMode.values)
                        mode: mode.label,
                    },
                    onSelected: (SignatureTargetMode val) =>
                        setState(() => _targetMode = val),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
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
                          label: 'Place signature',
                          onPressed: _selectedSignature != null
                              ? _placeSignature
                              : null,
                        ),
                      ),
                    ],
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
