import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../domain/import_rules.dart';

class ImportSummaryDialog extends StatelessWidget {
  const ImportSummaryDialog({
    super.key,
    required this.plan,
    this.isReport = false,
  });

  final ImportBatchPlan plan;

  /// Shown after the import: only what did not work, and nothing to decide.
  final bool isReport;

  /// Tells which files could not be imported, and why.
  static Future<void> showFailed(
    BuildContext context,
    List<RejectedImport> failed,
  ) {
    return showDialog<void>(
      context: context,
      builder: (_) => ImportSummaryDialog(
        plan: ImportBatchPlan(
          accepted: const <AcceptedImport>[],
          rejected: failed,
        ),
        isReport: true,
      ),
    );
  }

  static Future<bool?> show(BuildContext context, ImportBatchPlan plan) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ImportSummaryDialog(plan: plan),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return AppDialog(
      title: 'Import summary',
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 280),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                isReport
                    ? plan.rejected.length == 1
                          ? '1 file could not be imported'
                          : '${plan.rejected.length} files could not be imported'
                    : summaryText(plan),
                style: AppTypography.headlineSm.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final AcceptedImport a in plan.accepted)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Symbols.check_circle_rounded,
                        size: 18,
                        color: doc.success,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          a.finalTitle,
                          style: AppTypography.bodyMd.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              for (final RejectedImport r in plan.rejected)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Symbols.error_rounded,
                        size: 18,
                        color: doc.destructive,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '${r.name} · ${r.reason}',
                          style: AppTypography.bodySm.copyWith(
                            color: doc.destructive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        if (isReport)
          PrimaryButton(
            label: 'OK',
            onPressed: () => Navigator.of(context).pop(),
          )
        else ...<Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        PrimaryButton(
          label: 'Continue',
          onPressed: plan.accepted.isEmpty
              ? null
              : () => Navigator.of(context).pop(true),
        ),
        ],
      ],
    );
  }
}
