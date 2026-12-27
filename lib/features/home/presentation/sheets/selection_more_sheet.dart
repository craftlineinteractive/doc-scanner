import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../app_lock/application/app_lock_providers.dart';
import '../../../app_lock/domain/document_lock_rules.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../tags/presentation/sheets/tag_picker_sheet.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';
import '../widgets/async_library_op_runner.dart';

/// Overflow sheet from the selection action bar (Favourites, Duplicate, Export).
class SelectionMoreSheet extends ConsumerWidget {
  const SelectionMoreSheet({super.key, required this.selectedIds});

  final Set<String> selectedIds;

  static Future<void> show(
    BuildContext context, {
    required Set<String> selectedIds,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: SelectionMoreSheet(selectedIds: selectedIds),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final List<ScanDocument> selectedDocs = library.documents
        .where((ScanDocument d) => selectedIds.contains(d.id))
        .toList();
    final bool allFav =
        selectedDocs.isNotEmpty && selectedDocs.every((d) => d.isFavorite);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            allFav ? Symbols.star_border_rounded : Symbols.star_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            allFav ? 'Remove from favourites' : 'Add to favourites',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () {
            final bool nowFav = ref
                .read(libraryStoreProvider.notifier)
                .toggleFavorite(selectedIds);
            ref.read(selectionProvider.notifier).clear();
            final NavigatorState nav = Navigator.of(context);
            nav.pop();
            showAppSnackbar(
              context: nav.context,
              message: nowFav
                  ? 'Added to favourites'
                  : 'Removed from favourites',
            );
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            Symbols.content_copy_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Duplicate',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () async {
            final Set<String> ids = Set<String>.from(selectedIds);
            final LibraryStoreNotifier store = ref.read(
              libraryStoreProvider.notifier,
            );
            final NavigatorState nav = Navigator.of(context);
            final BuildContext host = nav.context;
            if (!store.runsHeavyOpsAsync) {
              store.duplicateDocuments(ids);
              ref.read(selectionProvider.notifier).clear();
              nav.pop();
              showAppSnackbar(
                context: host,
                message: ids.length == 1
                    ? 'Document duplicated'
                    : '${ids.length} documents duplicated',
              );
              return;
            }
            ref.read(selectionProvider.notifier).clear();
            nav.pop();
            final List<ScanDocument>? created =
                await runAsyncLibraryOpWithProgress<List<ScanDocument>>(
                  hostContext: host,
                  title: 'Duplicating...',
                  subtitle: ids.length == 1
                      ? '1 document'
                      : '${ids.length} documents',
                  action: (cancelToken) => store.duplicateDocumentsAsync(
                    ids,
                    cancelToken: cancelToken,
                  ),
                );
            if (created == null || created.isEmpty || !host.mounted) return;
            showAppSnackbar(
              context: host,
              message: created.length == 1
                  ? 'Document duplicated'
                  : '${created.length} documents duplicated',
            );
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            Symbols.label_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Edit tags',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () {
            final Set<String> ids = Set<String>.from(selectedIds);
            ref.read(selectionProvider.notifier).clear();
            final NavigatorState nav = Navigator.of(context);
            nav.pop();
            TagPickerSheet.show(nav.context, docIds: ids);
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            Symbols.lock_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Lock',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () async {
            final Set<String> ids = Set<String>.from(selectedIds);
            final LibraryStoreNotifier store = ref.read(
              libraryStoreProvider.notifier,
            );
            final NavigatorState nav = Navigator.of(context);
            final BuildContext host = nav.context;
            ref.read(selectionProvider.notifier).clear();
            nav.pop();
            if (store.runsHeavyOpsAsync) {
              showStubNotice(
                host,
                StubKind.nativeFeature,
                ids.length == 1 ? 'Lock document' : 'Lock documents',
              );
              return;
            }
            final bool hasPin = ref.read(pinVaultProvider).hasPin;
            if (!canLockDocument(hasPin: hasPin).allowed) {
              final bool? setup = await ConfirmDialog.show(
                context: host,
                title: 'Set up app lock first',
                message: 'Locked documents need a PIN to open.',
                confirmLabel: 'Set up',
                isDestructive: false,
                cancelLabel: 'Cancel',
              );
              if (setup != true || !host.mounted) return;
              final bool? done = await host.push<bool>(AppRoutes.pinSetup);
              if (done != true || !host.mounted) return;
            }
            store.setDocumentLocked(ids, true);
            if (host.mounted) {
              showAppSnackbar(
                context: host,
                message: ids.length == 1
                    ? 'Document locked'
                    : '${ids.length} documents locked',
                onUndo: () => store.undoLastAction(),
              );
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            Symbols.lock_open_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Unlock',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () async {
            final Set<String> ids = Set<String>.from(selectedIds);
            final LibraryStoreNotifier store = ref.read(
              libraryStoreProvider.notifier,
            );
            final NavigatorState nav = Navigator.of(context);
            final BuildContext host = nav.context;
            ref.read(selectionProvider.notifier).clear();
            nav.pop();
            if (store.runsHeavyOpsAsync) {
              showStubNotice(
                host,
                StubKind.nativeFeature,
                ids.length == 1 ? 'Unlock document' : 'Unlock documents',
              );
              return;
            }
            final bool hasPin = ref.read(pinVaultProvider).hasPin;
            if (hasPin) {
              final bool? ok = await host.push<bool>(AppRoutes.pinVerify);
              if (ok != true) return;
            }
            store.setDocumentLocked(ids, false);
            if (host.mounted) {
              showAppSnackbar(
                context: host,
                message: ids.length == 1
                    ? 'Document unlocked'
                    : '${ids.length} documents unlocked',
                onUndo: () => store.undoLastAction(),
              );
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: AppSpacing.xs,
          leading: Icon(
            Symbols.ios_share_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Export',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () async {
            final int totalPages = selectedDocs.fold<int>(
              0,
              (int sum, ScanDocument d) => sum + d.pageCount,
            );
            final String title = selectedDocs.length == 1
                ? selectedDocs.first.title
                : 'Selected_Documents';
            final NavigatorState nav = Navigator.of(context);
            final BuildContext host = nav.context;
            nav.pop();
            final bool ok = await requireDocumentsUnlock(
              host,
              ref,
              selectedDocs,
            );
            if (ok && host.mounted) {
              ExportSheet.openForDocument(
                host,
                ref,
                ids: <String>[for (final ScanDocument d in selectedDocs) d.id],
                title: title,
                pageCount: totalPages > 0 ? totalPages : 1,
              );
            }
          },
        ),
      ],
    );
  }
}
