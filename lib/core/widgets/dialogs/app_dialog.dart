import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/surface_theme.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';
import 'dialog_action_row.dart';

/// Standard themed dialog container with a 28 radius.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.icon,
    this.onClose,
  });

  final String title;
  final Widget content;
  final List<Widget>? actions;
  final Widget? icon;

  /// Shows a round close button beside the title.
  final VoidCallback? onClose;

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    List<Widget>? actions,
    Widget? icon,
  }) {
    return showDialog<T>(
      context: context,
      builder: (context) => AppDialog(
        title: title,
        content: content,
        actions: actions,
        icon: icon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.roundedDialog),
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: SurfaceTheme(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                icon!,
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.headlineMd.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (onClose != null)
                    IconCircleButton(
                      icon: const Icon(Symbols.close_rounded),
                      onPressed: onClose,
                      size: 36,
                      backgroundColor: context.docColors.surfaceSubdued,
                      tooltip: 'Close',
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // Long content scrolls so the buttons always stay reachable.
              Flexible(child: SingleChildScrollView(child: content)),
              if (actions != null && actions!.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                DialogActionRow(actions: actions!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
