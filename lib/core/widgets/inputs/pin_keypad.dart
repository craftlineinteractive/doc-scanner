import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// 3x4 PIN keypad (digits 0–9, optional biometric button, backspace) with
/// >=56dp touch targets and accessibility Semantics.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.showBiometric = false,
    this.enabled = true,
    this.compact = false,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final bool showBiometric;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final double keySize = compact ? 58 : 66;
    final double rowGap = compact ? AppSpacing.xs : AppSpacing.sm;
    final double colGap = compact ? AppSpacing.md : AppSpacing.lg;

    Widget buildRow(List<Widget> cells) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          cells[0],
          SizedBox(width: colGap),
          cells[1],
          SizedBox(width: colGap),
          cells[2],
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        buildRow(<Widget>[
          _DigitKey(
            digit: '1',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '2',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '3',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
        ]),
        SizedBox(height: rowGap),
        buildRow(<Widget>[
          _DigitKey(
            digit: '4',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '5',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '6',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
        ]),
        SizedBox(height: rowGap),
        buildRow(<Widget>[
          _DigitKey(
            digit: '7',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '8',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _DigitKey(
            digit: '9',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
        ]),
        SizedBox(height: rowGap),
        buildRow(<Widget>[
          if (showBiometric && onBiometric != null)
            _IconKey(
              icon: Symbols.fingerprint_rounded,
              tooltip: 'Unlock with fingerprint or face',
              size: keySize,
              enabled: enabled,
              onTap: onBiometric!,
            )
          else
            SizedBox(width: keySize, height: keySize),
          _DigitKey(
            digit: '0',
            size: keySize,
            enabled: enabled,
            onTap: onDigit,
          ),
          _IconKey(
            icon: Symbols.backspace_rounded,
            tooltip: 'Backspace',
            size: keySize,
            enabled: enabled,
            onTap: onBackspace,
          ),
        ]),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final String digit;
  final double size;
  final bool enabled;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: enabled,
      label: digit,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: docColors.controlFill,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? () => onTap(digit) : null,
            child: Center(
              child: Text(
                digit,
                style: AppTypography.headlineLg.copyWith(
                  color: enabled
                      ? onSurface
                      : onSurface.withValues(alpha: 0.38),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? onTap : null,
            child: Center(
              child: Icon(
                icon,
                size: 24,
                color: enabled ? onSurface : onSurface.withValues(alpha: 0.38),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
