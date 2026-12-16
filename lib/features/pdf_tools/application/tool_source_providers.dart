import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/pdf_password_checker.dart';
import '../domain/pdf_source.dart';
import '../domain/pdf_tools_repository.dart';
import '../presentation/dialogs/unlock_dialog.dart';

final Provider<PdfToolsRepository> pdfToolsRepositoryProvider =
    Provider<PdfToolsRepository>(
      (Ref ref) => const InMemoryPdfToolsRepository(),
    );

final Provider<PdfPasswordChecker> pdfPasswordCheckerProvider =
    Provider<PdfPasswordChecker>((Ref ref) => InMemoryPdfPasswordChecker());

/// Sample text for Text-to-PDF `?state=seeded` gallery previews (empty in prod).
final Provider<String> textToPdfSampleProvider = Provider<String>(
  (Ref ref) => '',
);

/// Session-only set of encrypted PDF source IDs unlocked by the user.
class UnlockedPdfIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void markUnlocked(String sourceId) {
    state = <String>{...state, sourceId};
  }

  bool isUnlocked(String sourceId) => state.contains(sourceId);

  void reset() => state = <String>{};
}

final NotifierProvider<UnlockedPdfIdsNotifier, Set<String>>
unlockedPdfIdsProvider = NotifierProvider<UnlockedPdfIdsNotifier, Set<String>>(
  UnlockedPdfIdsNotifier.new,
);

/// Finds a [PdfSource] by [sourceId], or returns null.
PdfSource? findPdfSourceById(WidgetRef ref, String? sourceId) {
  if (sourceId == null || sourceId.isEmpty) return null;
  final List<PdfSource> sources = ref
      .read(pdfToolsRepositoryProvider)
      .getSources();
  for (final PdfSource s in sources) {
    if (s.id == sourceId) return s;
  }
  return null;
}

/// Prompts [UnlockDialog] when [source] is encrypted and not yet unlocked.
Future<bool> requireUnlocked(
  BuildContext context,
  WidgetRef ref,
  PdfSource source,
) async {
  if (!source.isEncrypted) return true;
  if (ref.read(unlockedPdfIdsProvider).contains(source.id)) return true;
  return UnlockDialog.show(context, source: source);
}
