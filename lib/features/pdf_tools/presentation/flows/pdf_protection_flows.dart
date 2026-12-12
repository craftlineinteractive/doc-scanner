import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../export/application/export_options_provider.dart';
import '../../../export/presentation/dialogs/set_password_dialog.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../dialogs/unlock_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';

/// Runs the Add Password flow (Pro-gated + SetPasswordDialog + simulated job).
Future<void> runAddPasswordFlow(
  BuildContext context,
  WidgetRef ref, {
  PdfSource? source,
}) async {
  final PdfSource? target =
      source ?? await PdfSourcePickerSheet.pickSingle(context);
  if (target == null || !context.mounted) return;

  if (target.isEncrypted) {
    showAppSnackbar(
      context: context,
      message: 'This PDF already has a password',
    );
    return;
  }

  final bool isPro = ref.read(isPremiumProvider);
  if (!isPro) {
    GoRouter.maybeOf(context)?.push('${AppRoutes.premium}?plan=yearly');
    return;
  }

  final String? password = await SetPasswordDialog.show(context);
  if (password == null || !context.mounted) return;

  await SimulatedJobDialog.run(
    context,
    ref,
    label: 'Protecting PDF...',
    pageCount: target.pageCount,
    result: ToolResult(
      title: 'Password added',
      fileNames: <String>['${target.baseName}_protected.pdf'],
      sizeLabel: target.sizeLabel,
      pageCount: target.pageCount,
    ),
  );
}

/// Runs the Unlock PDF flow (info dialog if unencrypted, else UnlockDialog + job).
Future<void> runUnlockPdfFlow(
  BuildContext context,
  WidgetRef ref, {
  PdfSource? source,
}) async {
  final PdfSource? target =
      source ?? await PdfSourcePickerSheet.pickSingle(context);
  if (target == null || !context.mounted) return;

  if (!target.isEncrypted) {
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AppDialog(
        title: 'Not password protected',
        content: Text(
          "This PDF isn't password protected.",
          style: AppTypography.bodyMd,
        ),
        actions: <Widget>[
          TextActionButton(
            label: 'OK',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
    return;
  }

  final bool unlocked = await UnlockDialog.show(context, source: target);
  if (!unlocked || !context.mounted) return;

  await SimulatedJobDialog.run(
    context,
    ref,
    label: 'Removing password...',
    pageCount: target.pageCount,
    result: ToolResult(
      title: 'Password removed',
      fileNames: <String>['${target.baseName}_unlocked.pdf'],
      sizeLabel: target.sizeLabel,
      pageCount: target.pageCount,
    ),
  );
}
