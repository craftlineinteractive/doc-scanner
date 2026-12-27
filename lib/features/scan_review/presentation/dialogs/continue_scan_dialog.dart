import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../application/scan_draft_provider.dart';
import '../../application/scan_session_provider.dart';
import 'discard_scan_dialog.dart';

/// Offers the scan that was not finished when the app stopped. Closing the
/// question without an answer keeps the scan for the next time.
Future<void> offerUnfinishedScan(BuildContext context, WidgetRef ref) async {
  if (ref.read(scanDraftStoreProvider) == null) return;
  final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
  if (ref.read(scanSessionProvider).pages.isNotEmpty) return;
  final ScanSessionState? found = await session.pendingDraft();
  if (session.wasOffered) return session.offer;
  if (found == null || !context.mounted) return;
  if (ref.read(scanSessionProvider).pages.isNotEmpty) return;
  session.wasOffered = true;
  return session.offer = _ask(context, session, found);
}

Future<void> _ask(
  BuildContext context,
  ScanSessionNotifier session,
  ScanSessionState found,
) async {
  while (true) {
    final bool? goOn = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) =>
          ContinueScanDialog(pageCount: found.pageCount),
    );
    if (goOn == null || !context.mounted) return;
    if (goOn) {
      await session.restoreDraft();
      if (context.mounted) unawaited(context.push(AppRoutes.reviewScan));
      return;
    }
    final bool? gone = await DiscardScanDialog.show(
      context,
      pageCount: found.pageCount,
      onConfirmDiscard: () => unawaited(session.discard()),
    );
    // Not sure after all: ask the first question again.
    if (gone == true || !context.mounted) return;
  }
}

class ContinueScanDialog extends StatelessWidget {
  const ContinueScanDialog({super.key, required this.pageCount});

  final int pageCount;

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Continue your scan?',
    content: Text(
      pageCount == 1
          ? 'A scan with 1 page was not saved.'
          : 'A scan with $pageCount pages was not saved.',
      style: AppTypography.bodyMd.copyWith(color: context.mutedText),
    ),
    actions: <Widget>[
      TextActionButton(
        label: 'Discard',
        isDestructive: true,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      TextActionButton(
        label: 'Continue',
        onPressed: () => Navigator.of(context).pop(true),
      ),
    ],
  );
}
