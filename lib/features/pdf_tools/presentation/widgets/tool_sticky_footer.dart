import 'package:flutter/material.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

/// Sticky bottom bar showing a validation reason above a full-width primary CTA.
class ToolStickyFooter extends StatelessWidget {
  const ToolStickyFooter({
    super.key,
    required this.buttonLabel,
    required this.onPressed,
    this.errorReason,
  });

  final String buttonLabel;
  final VoidCallback? onPressed;
  final String? errorReason;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: docColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            AppSpacing.sm,
            AppSpacing.screenMargin,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (errorReason != null) ...<Widget>[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    errorReason!,
                    style: AppTypography.bodySm.copyWith(
                      color: docColors.destructiveText,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              PrimaryButton(label: buttonLabel, onPressed: onPressed),
            ],
          ),
        ),
      ),
    );
  }
}
