import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/pin_dots.dart';
import '../../../../core/widgets/inputs/pin_keypad.dart';
import '../../application/pin_setup_controller.dart';

/// Full-screen 2-step PIN creation and confirmation flow.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key, this.isChangePin = false});

  final bool isChangePin;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  int _shakeTrigger = 0;

  Future<void> _handleClose() async {
    final PinSetupState setup = ref.read(pinSetupProvider);
    if (!setup.hasAnyInput) {
      if (mounted) Navigator.of(context).pop(false);
      return;
    }
    final bool? discard = await ConfirmDialog.show(
      context: context,
      title: 'Cancel PIN setup?',
      message: 'Your PIN changes will not be saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Continue',
      isDestructive: true,
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _handleSubmit() async {
    final PinSetupController ctrl = ref.read(pinSetupProvider.notifier);
    final bool completed = await ctrl.submit();
    if (!mounted) return;
    if (completed) {
      showAppSnackbar(
        context: context,
        message: widget.isChangePin ? 'PIN changed' : 'App lock turned on',
      );
      Navigator.of(context).pop(true);
      return;
    }
    final PinSetupState next = ref.read(pinSetupProvider);
    if (next.error != null) {
      setState(() => _shakeTrigger++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final PinSetupState setup = ref.watch(pinSetupProvider);
    final PinSetupController ctrl = ref.read(pinSetupProvider.notifier);
    final bool isCreate = setup.step == PinSetupStep.create;
    final String title = isCreate
        ? (widget.isChangePin ? 'Create a new PIN' : 'Create a PIN')
        : 'Confirm your PIN';
    final String subtitle = isCreate
        ? 'Use 4 to 6 digits'
        : 'Re-enter your PIN to confirm';
    final double height = MediaQuery.sizeOf(context).height;
    final bool compact = height < 680;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _handleClose();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin,
                  vertical: AppSpacing.sm,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconCircleButton(
                          icon: const Icon(Symbols.close_rounded),
                          backgroundColor: context.docColors.controlFill,
                          tooltip: 'Cancel PIN setup',
                          onPressed: _handleClose,
                        ),
                      ),
                      Column(
                        children: <Widget>[
                          AppLogo(size: compact ? 44 : 56),
                          SizedBox(
                            height: compact ? AppSpacing.sm : AppSpacing.md,
                          ),
                          Text(
                            title,
                            style: AppTypography.headlineLg.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            subtitle,
                            style: AppTypography.bodyMd.copyWith(
                              color: context.mutedText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(
                            height: compact ? AppSpacing.md : AppSpacing.lg,
                          ),
                          PinDots(
                            filledCount: setup.enteredDigits.length,
                            hasError: setup.error != null,
                            shakeTrigger: _shakeTrigger,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SizedBox(
                            height:
                                MediaQuery.textScalerOf(context).scale(12) * 2,
                            child: Semantics(
                              liveRegion: true,
                              child: setup.error == null
                                  ? const SizedBox.shrink()
                                  : Text(
                                      setup.error!,
                                      style: AppTypography.bodySm.copyWith(
                                        color: docColors.destructiveText,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: <Widget>[
                          PinKeypad(
                            compact: compact,
                            onDigit: ctrl.appendDigit,
                            onBackspace: ctrl.backspace,
                          ),
                          SizedBox(
                            height: compact ? AppSpacing.sm : AppSpacing.md,
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: PrimaryButton(
                              label: isCreate ? 'Continue' : 'Confirm',
                              onPressed: setup.canSubmit ? _handleSubmit : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
