import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../application/saved_signatures_provider.dart';
import '../../domain/saved_signature.dart';
import '../sheets/signature_pad_sheet.dart';
import '../widgets/signature_strokes_painter.dart';

/// Displays and manages up to 5 saved handwritten signatures.
class SignatureManagerScreen extends ConsumerStatefulWidget {
  const SignatureManagerScreen({super.key, this.initialState});

  /// Gallery preview hook (`padEmpty`, `padDrawn`, `padLimit`).
  final String? initialState;

  @override
  ConsumerState<SignatureManagerScreen> createState() =>
      _SignatureManagerScreenState();
}

class _SignatureManagerScreenState
    extends ConsumerState<SignatureManagerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openInitialModal());
  }

  @override
  void didUpdateWidget(covariant SignatureManagerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (Navigator.of(context).canPop() && oldWidget.initialState != null) {
          Navigator.of(context).pop();
        }
        _openInitialModal();
      });
    }
  }

  void _openInitialModal() {
    if (!mounted) return;
    if (widget.initialState == 'padEmpty' ||
        widget.initialState == 'padLimit') {
      SignaturePadSheet.show(context, initialDrawn: false);
    } else if (widget.initialState == 'padDrawn') {
      SignaturePadSheet.show(context, initialDrawn: true);
    }
  }

  void _deleteSignature(SavedSignature signature) {
    final SavedSignaturesNotifier notifier = ref.read(
      savedSignaturesProvider.notifier,
    );
    notifier.delete(signature.id);
    showAppSnackbar(
      context: context,
      message: 'Signature deleted',
      onUndo: notifier.undoDelete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);
    final DocColors docColors = context.docColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Signatures'),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: sigState.items.isEmpty
                  ? EmptyState(
                      primaryIcon: Symbols.draw_rounded,
                      title: 'No signatures yet',
                      description: 'Create one to sign documents in seconds.',
                      showScanHints: false,
                      action: PrimaryButton(
                        label: 'Create signature',
                        onPressed: () => SignaturePadSheet.show(context),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.screenMargin),
                      itemCount: sigState.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.cardGap),
                      itemBuilder: (BuildContext context, int index) {
                        final SavedSignature item = sigState.items[index];
                        return _SignatureCard(
                          signature: item,
                          surface: surface,
                          hairline: docColors.hairline,
                          isDark: isDark,
                          onDelete: () => _deleteSignature(item),
                        );
                      },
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
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: 'Create signature',
                      icon: const Icon(Symbols.draw_rounded),
                      onPressed: () => SignaturePadSheet.show(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SecondaryButton(
                      label: 'Scan a signature',
                      icon: const Icon(Symbols.photo_camera_rounded),
                      onPressed: () =>
                          context.push('${AppRoutes.camera}?mode=signature'),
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

class _SignatureCard extends StatelessWidget {
  const _SignatureCard({
    required this.signature,
    required this.surface,
    required this.hairline,
    required this.isDark,
    required this.onDelete,
  });

  final SavedSignature signature;
  final Color surface;
  final Color hairline;
  final bool isDark;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: hairline),
        boxShadow: isDark ? null : AppShadows.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: 84,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              // Signature ink preview sits on white paper.
              color: AnnotationPalette.paperWhite,
              borderRadius: AppRadii.roundedInput,
              border: Border.all(color: hairline),
            ),
            child: CustomPaint(
              painter: SignatureStrokesPainter(
                strokes: signature.strokes,
                colorKey: signature.colorKey,
                widthNorm: signature.widthNorm,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      signature.name,
                      style: AppTypography.headlineSm.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      signature.createdLabel,
                      style: AppTypography.bodySm.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconCircleButton(
                icon: Icon(
                  Symbols.delete_outline_rounded,
                  color: context.docColors.destructive,
                ),
                tooltip: 'Delete signature',
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
