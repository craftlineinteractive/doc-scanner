import 'dart:async';
import 'package:flutter/material.dart' hide LockState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/brand/app_logo.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/inputs/pin_dots.dart';
import '../../../../core/widgets/inputs/pin_keypad.dart';
import '../../application/app_lock_providers.dart';
import '../../domain/app_lock_settings.dart';
import '../../domain/biometric_policy.dart';
import '../../domain/lockout_policy.dart';
import '../sheets/forgot_pin_sheet.dart';

enum LockScreenMode { appLock, documentGate, verifyCurrent }

/// Full-screen PIN & biometric unlock screen (app lock, document gate, or verify).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({
    super.key,
    this.mode = LockScreenMode.appLock,
    this.documentTitle,
    this.seededEnteredCount = 0,
    this.seededErrorMessage,
    this.freezeCountdown = false,
    this.onUnlocked,
  });

  final LockScreenMode mode;
  final String? documentTitle;
  final int seededEnteredCount;
  final String? seededErrorMessage;
  final bool freezeCountdown;
  final VoidCallback? onUnlocked;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _entered = '';
  int _shakeTrigger = 0;
  String? _statusMessage;
  BiometricAvailability _bioAvailability = BiometricAvailability.available;
  bool _bioBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.seededEnteredCount > 0) {
      _entered = '0' * widget.seededEnteredCount.clamp(0, 6);
    }
    _statusMessage = widget.seededErrorMessage;
    _loadBiometrics();
  }

  @override
  void dispose() {
    _entered = '';
    super.dispose();
  }

  Future<void> _loadBiometrics() async {
    final BiometricAvailability avail = await ref
        .read(biometricProvider)
        .availability();
    if (mounted) {
      setState(() => _bioAvailability = avail);
    }
  }

  void _appendDigit(String d) {
    if (_entered.length >= 6) return;
    setState(() {
      _entered = '$_entered$d';
      _statusMessage = null;
    });
  }

  void _backspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _statusMessage = null;
    });
  }

  Future<void> _submitPin() async {
    final String candidate = _entered;
    setState(() => _entered = '');
    final bool ok = await ref
        .read(lockStateProvider.notifier)
        .unlockWithPin(candidate);
    if (!mounted) return;
    if (ok) {
      if (widget.onUnlocked != null) {
        widget.onUnlocked!();
      } else if (widget.mode != LockScreenMode.appLock) {
        Navigator.of(context).pop(true);
      }
      return;
    }

    final LockState lockState = ref.read(lockStateProvider);
    final int? left = attemptsBeforeLockout(lockState.failedAttempts);
    final String msg;
    if (left == null) {
      msg = '';
    } else if (left <= 2) {
      msg =
          'Incorrect PIN · $left ${left == 1 ? 'attempt' : 'attempts'} left before a temporary lock';
    } else {
      msg = 'Incorrect PIN';
    }
    setState(() {
      _shakeTrigger++;
      _statusMessage = msg.isEmpty ? null : msg;
    });
  }

  Future<void> _triggerBiometric() async {
    if (_bioBusy) return;
    setState(() => _bioBusy = true);
    final bool ok = await ref
        .read(lockStateProvider.notifier)
        .unlockWithBiometric(reason: 'Unlock Doc Scanner');
    if (!mounted) return;
    setState(() => _bioBusy = false);
    if (ok) {
      if (widget.onUnlocked != null) {
        widget.onUnlocked!();
      } else if (widget.mode != LockScreenMode.appLock) {
        Navigator.of(context).pop(true);
      }
      return;
    }
    setState(() {
      _shakeTrigger++;
      _statusMessage = 'Fingerprint not recognised. Use your PIN.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final AppLockSettings settings = ref.watch(appLockSettingsProvider);
    final LockState lockState = ref.watch(lockStateProvider);
    final bool hasPin = ref.watch(pinVaultProvider).hasPin;
    final DateTime now = ref.read(clockProvider)();
    final Duration lockoutLeft = remainingLockout(lockState.lockedUntil, now);
    final bool isLockedOut = lockoutLeft > Duration.zero;
    final bool offerBio =
        widget.mode != LockScreenMode.verifyCurrent &&
        shouldOfferBiometric(
          enabled: settings.enabled,
          biometricEnabled: settings.biometricEnabled,
          availability: _bioAvailability,
          consecutiveBiometricFailures: lockState.consecutiveBiometricFailures,
          pinExists: hasPin,
        );

    final String title = switch (widget.mode) {
      LockScreenMode.appLock => 'Doc Scanner is locked',
      LockScreenMode.documentGate => 'Enter PIN to open',
      LockScreenMode.verifyCurrent => 'Enter your current PIN',
    };

    final double height = MediaQuery.sizeOf(context).height;
    final bool compact = height < 680;
    final bool canPop = widget.mode != LockScreenMode.appLock;

    return PopScope(
      canPop: canPop,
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
                      if (canPop)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconCircleButton(
                            icon: const Icon(Symbols.close_rounded),
                            backgroundColor: context.docColors.controlFill,
                            tooltip: 'Cancel',
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                        )
                      else
                        const SizedBox(height: AppSpacing.md),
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
                          if (widget.documentTitle != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              widget.documentTitle!,
                              style: AppTypography.bodyMd.copyWith(
                                color: context.mutedText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                          SizedBox(
                            height: compact ? AppSpacing.md : AppSpacing.lg,
                          ),
                          PinDots(
                            filledCount: _entered.length,
                            hasError: isLockedOut || _statusMessage != null,
                            shakeTrigger: _shakeTrigger,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SizedBox(
                            height:
                                MediaQuery.textScalerOf(context).scale(12) * 3,
                            child: Semantics(
                              liveRegion: true,
                              child: isLockedOut
                                  ? _CountdownBanner(
                                      lockedUntil: lockState.lockedUntil!,
                                      freeze: widget.freezeCountdown,
                                      onExpired: () {
                                        if (mounted) setState(() {});
                                      },
                                    )
                                  : (_statusMessage == null
                                        ? const SizedBox.shrink()
                                        : Text(
                                            _statusMessage!,
                                            style: AppTypography.bodySm
                                                .copyWith(
                                                  color:
                                                      docColors.destructiveText,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                            textAlign: TextAlign.center,
                                          )),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: <Widget>[
                          PinKeypad(
                            compact: compact,
                            enabled: !isLockedOut,
                            showBiometric: offerBio,
                            onBiometric: _triggerBiometric,
                            onDigit: _appendDigit,
                            onBackspace: _backspace,
                          ),
                          SizedBox(
                            height: compact ? AppSpacing.xs : AppSpacing.sm,
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: PrimaryButton(
                              label: 'Unlock',
                              onPressed: (!isLockedOut && _entered.length >= 4)
                                  ? _submitPin
                                  : null,
                            ),
                          ),
                          if (widget.mode !=
                              LockScreenMode.verifyCurrent) ...<Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            TextActionButton(
                              label: 'Forgot PIN?',
                              onPressed: () => ForgotPinSheet.show(context),
                            ),
                          ],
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

class _CountdownBanner extends ConsumerStatefulWidget {
  const _CountdownBanner({
    required this.lockedUntil,
    required this.freeze,
    required this.onExpired,
  });

  final DateTime lockedUntil;
  final bool freeze;
  final VoidCallback onExpired;

  @override
  ConsumerState<_CountdownBanner> createState() => _CountdownBannerState();
}

class _CountdownBannerState extends ConsumerState<_CountdownBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.freeze) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final DateTime now = ref.read(clockProvider)();
        if (remainingLockout(widget.lockedUntil, now) == Duration.zero) {
          _timer?.cancel();
          widget.onExpired();
        } else {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = ref.read(clockProvider)();
    final Duration left = remainingLockout(widget.lockedUntil, now);
    return Text(
      'Too many attempts. Try again in ${formatCountdown(left)}',
      style: AppTypography.bodySm.copyWith(
        color: context.docColors.destructiveText,
        fontWeight: FontWeight.w600,
      ),
      textAlign: TextAlign.center,
    );
  }
}
