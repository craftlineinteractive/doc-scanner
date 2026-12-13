import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/selection/selection_action_bar.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';
import '../dialogs/bulk_delete_dialog.dart';
import '../dialogs/merge_dialog.dart';
import '../sheets/move_to_folder_sheet.dart';
import '../sheets/selection_more_sheet.dart';

/// Wired 5-action bottom bar shared by Home and Folder Detail in selection mode.
class LibrarySelectionBar extends ConsumerWidget {
  const LibrarySelectionBar({super.key, required this.selectedIds});

  final Set<String> selectedIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SelectionActionBar(
      selectedCount: selectedIds.length,
      onShare: () => showAppSnackbar(
        context: context,
        message: 'Share is coming later',
      ),
      onMerge: () async {
        final List<ScanDocument> selectedDocs = ref
            .read(libraryStoreProvider)
            .documents
            .where((ScanDocument d) => selectedIds.contains(d.id))
            .toList();
        final bool ok = await requireDocumentsUnlock(
          context,
          ref,
          selectedDocs,
        );
        if (!ok || !context.mounted) return;
        MergeDialog.show(context, documentIds: selectedIds.toList());
      },
      onMove: () => MoveToFolderSheet.show(
        context,
        documentIds: selectedIds,
        onMoved: () => ref.read(selectionProvider.notifier).clear(),
      ),
      onDelete: () => BulkDeleteDialog.show(
        context,
        documentIds: selectedIds,
      ),
      onMore: () => SelectionMoreSheet.show(
        context,
        selectedIds: selectedIds,
      ),
    );
  }
}
