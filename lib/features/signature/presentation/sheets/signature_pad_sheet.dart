import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../../annotation/domain/geometry.dart';
import '../../../annotation/domain/normalized_point.dart';
import '../../application/saved_signatures_provider.dart';
import '../../data/mock_signatures.dart';
import '../../domain/saved_signature.dart';
import '../widgets/signature_pad_controls.dart';
import '../widgets/signature_strokes_painter.dart';

/// Tall keyboard-safe bottom sheet for drawing and naming a handwritten signature.
class SignaturePadSheet extends ConsumerStatefulWidget {
  const SignaturePadSheet({super.key, this.initialDrawn = false});

  /// Pre-populates sample strokes (used by UI Gallery states).
  final bool initialDrawn;

  static Future<SavedSignature?> show(
    BuildContext context, {
    bool initialDrawn = false,
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<SavedSignature>(
      context: context,
      title: 'Create signature',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: SignaturePadSheet(initialDrawn: initialDrawn),
      ),
    );
  }

  @override
  ConsumerState<SignaturePadSheet> createState() => _SignaturePadSheetState();
}

class _SignaturePadSheetState extends ConsumerState<SignaturePadSheet> {
  final ValueNotifier<List<List<NormalizedPoint>>> _strokes =
      ValueNotifier<List<List<NormalizedPoint>>>(
        const <List<NormalizedPoint>>[],
      );
  final ValueNotifier<List<NormalizedPoint>?> _activeStroke =
      ValueNotifier<List<NormalizedPoint>?>(null);
  late final TextEditingController _nameController;

  String _colorKey = AnnotationPalette.inkKey;
  SignatureThickness _thickness = SignatureThickness.medium;
  bool _saveForLater = true;

  @override
  void initState() {
    super.initState();
    final List<SavedSignature> existing = ref
        .read(savedSignaturesProvider)
        .items;
    _nameController = TextEditingController(
      text: nextDefaultSignatureName(existing),
    );
    if (widget.initialDrawn) {
      _strokes.value = List<List<NormalizedPoint>>.from(
        kMockSavedSignatures.first.strokes,
      );
    }
  }

  @override
  void dispose() {
    _strokes.dispose();
    _activeStroke.dispose();
    _nameController.dispose();
    super.dispose();
  }

  NormalizedPoint _toPadPoint(Offset local, Size size) {
    return NormalizedPoint(
      (local.dx / size.width).clamp(0.0, 1.0),
      (local.dy / size.height).clamp(0.0, 1.0),
    );
  }

  void _onPanStart(DragStartDetails details, Size size) {
    _activeStroke.value = <NormalizedPoint>[
      _toPadPoint(details.localPosition, size),
    ];
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    final List<NormalizedPoint>? current = _activeStroke.value;
    if (current == null) return;
    final NormalizedPoint nextPt = _toPadPoint(details.localPosition, size);
    _activeStroke.value = <NormalizedPoint>[...current, nextPt];
  }

  void _onPanEnd() {
    final List<NormalizedPoint>? finished = _activeStroke.value;
    _activeStroke.value = null;
    if (finished == null || finished.isEmpty) return;
    _strokes.value = <List<NormalizedPoint>>[
      ..._strokes.value,
      simplifyPoints(finished, epsilon: 0.002),
    ];
  }

  void _save(List<SavedSignature> existing) {
    final NormalizedSignatureResult normalized = normalizeToBounds(
      _strokes.value,
    );
    final SavedSignaturesNotifier notifier = ref.read(
      savedSignaturesProvider.notifier,
    );
    final SavedSignature created = SavedSignature(
      id: notifier.nextId(),
      name: _nameController.text.trim(),
      strokes: normalized.strokes,
      aspectRatio: normalized.aspectRatio,
      colorKey: _colorKey,
      widthNorm: _thickness.widthNorm,
      createdLabel: 'Created just now',
    );
    if (_saveForLater) {
      notifier.add(created);
    } else {
      notifier.registerTransient(created);
    }
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);
    final String? nameError = validateSignatureName(
      _nameController.text,
      sigState.items,
    );
    final bool limitBlocked = _saveForLater && sigState.isAtLimit;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ValueListenableBuilder<List<List<NormalizedPoint>>>(
        valueListenable: _strokes,
        builder: (BuildContext context, List<List<NormalizedPoint>> strokes, _) {
          final bool drawable = isSignatureDrawable(strokes);
          final bool canSubmit = drawable && nameError == null && !limitBlocked;
          final bool hasInk = strokes.isNotEmpty;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (limitBlocked) ...<Widget>[
                  const InfoBanner(
                    title: 'Signature limit reached',
                    subtitle:
                        'You can save up to 5 signatures. Delete one to add another.',
                    icon: Icon(Symbols.warning_rounded),
                    isWarning: true,
                    subtitleMaxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Semantics(
                  label: 'Signature drawing pad',
                  hint:
                      'Drawing needs touch input; you can scan a signature instead',
                  child: AspectRatio(
                    aspectRatio: 1.9,
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final Size padSize = box.biggest;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (DragStartDetails d) =>
                              _onPanStart(d, padSize),
                          onPanUpdate: (DragUpdateDetails d) =>
                              _onPanUpdate(d, padSize),
                          onPanEnd: (_) => _onPanEnd(),
                          child: Container(
                            decoration: BoxDecoration(
                              // Paper drawing pad stays white for realistic ink preview.
                              color: AnnotationPalette.paperWhite,
                              borderRadius: AppRadii.roundedCard,
                              border: Border.all(color: docColors.hairline),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: RepaintBoundary(
                              child: Stack(
                                fit: StackFit.expand,
                                children: <Widget>[
                                  ValueListenableBuilder<
                                    List<NormalizedPoint>?
                                  >(
                                    valueListenable: _activeStroke,
                                    builder:
                                        (
                                          BuildContext context,
                                          List<NormalizedPoint>? active,
                                          _,
                                        ) {
                                          return CustomPaint(
                                            painter: SignatureStrokesPainter(
                                              strokes: strokes,
                                              activeStroke: active,
                                              colorKey: _colorKey,
                                              widthNorm: _thickness.widthNorm,
                                              showBaseline: true,
                                            ),
                                          );
                                        },
                                  ),
                                  if (!hasInk)
                                    Center(
                                      child: Text(
                                        'Sign here',
                                        style: AppTypography.headlineSm.copyWith(
                                          // Soft placeholder on white paper pad.
                                          color: const Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  drawable
                      ? 'Drawing needs touch input; you can scan a signature instead'
                      : 'Draw your signature to continue',
                  style: AppTypography.bodySm.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SignaturePadControls(
                  selectedColorKey: _colorKey,
                  selectedThickness: _thickness,
                  canUndo: hasInk,
                  onColorChanged: (String key) =>
                      setState(() => _colorKey = key),
                  onThicknessChanged: (SignatureThickness t) =>
                      setState(() => _thickness = t),
                  onUndo: () {
                    if (_strokes.value.isEmpty) return;
                    _strokes.value = _strokes.value.sublist(
                      0,
                      _strokes.value.length - 1,
                    );
                  },
                  onClear: () =>
                      _strokes.value = const <List<NormalizedPoint>>[],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: _nameController,
                  label: 'Signature name',
                  hintText: 'e.g. Signature 1',
                  maxLength: 24,
                  errorText: nameError,
                  inputFormatters: <TextInputFormatter>[
                    LengthLimitingTextInputFormatter(24),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSwitch(
                  title: 'Save for later',
                  value: _saveForLater,
                  onChanged: (bool val) => setState(() => _saveForLater = val),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SecondaryButton(
                        label: 'Cancel',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: PrimaryButton(
                        label: _saveForLater ? 'Save signature' : 'Use once',
                        onPressed: canSubmit
                            ? () => _save(sigState.items)
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
