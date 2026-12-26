import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_document.dart';
import '../../application/app_lock_providers.dart';
import '../../domain/document_lock_rules.dart';
import '../screens/lock_screen.dart';

/// Prompts for PIN/biometric unlock when [document] is locked and not yet unlocked in this session.
Future<bool> requireDocumentUnlock(
  BuildContext context,
  WidgetRef ref,
  ScanDocument document,
) {
  return requireDocumentsUnlock(context, ref, <ScanDocument>[document]);
}

/// Prompts once to unlock all locked documents in [documents] that require verification.
Future<bool> requireDocumentsUnlock(
  BuildContext context,
  WidgetRef ref,
  List<ScanDocument> documents,
) async {
  final bool hasPin = ref.read(pinVaultProvider).hasPin;
  final Set<String> sessionUnlocked = ref.read(
    sessionUnlockedDocumentsProvider,
  );
  final List<ScanDocument> needsUnlock = documents
      .where(
        (ScanDocument d) => requiresUnlock(
          isLocked: d.isLocked,
          hasPin: hasPin,
          isSessionUnlocked: sessionUnlocked.contains(d.id),
        ),
      )
      .toList();

  if (needsUnlock.isEmpty) return true;
  if (!context.mounted) return false;

  final String subtitle = needsUnlock.length == 1
      ? needsUnlock.first.title
      : '${needsUnlock.length} locked documents';

  final bool? unlocked = await Navigator.of(context, rootNavigator: true)
      .push<bool>(
        MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (BuildContext _) => LockScreen(
            mode: LockScreenMode.documentGate,
            documentTitle: subtitle,
          ),
        ),
      );
  if (unlocked == true) {
    ref
        .read(sessionUnlockedDocumentsProvider.notifier)
        .unlockAll(needsUnlock.map((ScanDocument d) => d.id));
    return true;
  }
  return false;
}
