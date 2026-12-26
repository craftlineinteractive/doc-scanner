import '../../theme/doc_colors.dart';
import 'secondary_button.dart';
import 'primary_button.dart';
import 'package:flutter/material.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

/// Marks an action placed in a dialog's button row, where text buttons become
/// equal-width pills: the last one filled, the others grey.
class DialogActionScope extends InheritedWidget {
  const DialogActionScope({
    super.key,
    required this.isPrimary,
    required super.child,
  });

  final bool isPrimary;

  static bool? maybeIsPrimaryOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DialogActionScope>()
      ?.isPrimary;

  @override
  bool updateShouldNotify(DialogActionScope oldWidget) =>
      isPrimary != oldWidget.isPrimary;
}

/// Text-only or icon-text action button with guaranteed 48px touch target.
class TextActionButton extends StatelessWidget {
  const TextActionButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.color,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final Color? color;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final bool? isPrimary = DialogActionScope.maybeIsPrimaryOf(context);
    if (isPrimary != null) {
      if (isDestructive) {
        return SecondaryButton(
          label: label,
          icon: icon,
          onPressed: onPressed,
          isDestructive: true,
        );
      }
      return isPrimary
          ? PrimaryButton(label: label, icon: icon, onPressed: onPressed)
          : SecondaryButton(label: label, icon: icon, onPressed: onPressed);
    }

    final Color effectiveColor = isDestructive
        ? context.docColors.destructiveText
        : (color ?? context.docColors.link);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: effectiveColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              IconTheme(
                data: IconThemeData(color: effectiveColor, size: 18),
                child: icon!,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                style: AppTypography.labelMd.copyWith(
                  color: effectiveColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
