import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../app_lock/application/app_lock_providers.dart';
import '../../../app_lock/domain/document_lock_rules.dart';
import '../../../app_lock/presentation/utils/document_unlock_gate.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../library/presentation/sheets/document_details_sheet.dart';
import '../../../scan_review/presentation/dialogs/doc_name_dialog.dart';
import '../../../tags/presentation/sheets/tag_picker_sheet.dart';
import '../../application/library_store.dart';
import '../dialogs/bulk_delete_dialog.dart';
import '../widgets/async_library_op_runner.dart';
import '../../../library/domain/document_details.dart';
import 'move_to_folder_sheet.dart';
import '../../../library/presentation/widgets/document_thumbnail.dart';

/// Bottom sheet presenting quick actions for a single document card.
class DocumentOptionsSheet extends ConsumerWidget {
  const DocumentOptionsSheet({super.key, required this.document});

  final ScanDocument document;

  static Future<void> show(
    BuildContext context, {
    required ScanDocument document,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: DocumentOptionsSheet(document: document),
    );
  }

  static void showRenameDialog(
    BuildContext context, {
    required ScanDocument document,
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final LibraryState library = container.read(libraryStoreProvider);
    final List<String> siblingNames = library.documents
        .where((d) => d.folderId == document.folderId && d.id != document.id)
        .map((d) => d.title)
        .toList();
    DocNameDialog.show(
      context,
      initialName: document.title,
      existingNames: siblingNames,
      onSave: (String nextName) {
        container
            .read(libraryStoreProvider.notifier)
            .renameDocument(document.id, nextName);
        showAppSnackbar(context: context, message: 'Document renamed');
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final ScanDocument doc = library.documents.firstWhere(
      (d) => d.id == document.id,
      orElse: () => document,
    );
    final String pagesText = doc.pageCount == 1
        ? '1 page'
        : '${doc.pageCount} pages';
    final String sizeText = documentSizeText(
      doc.sizeMb,
      measured: doc.sizeBytesExact != null,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox(
                  width: 44,
                  height: 56,
                  child: DocumentThumbnail(
                    documentId: doc.id,
                    modifiedAt: doc.modifiedAt,
                    placeholder: MockDocumentPage(
                      variant: doc.thumbnailVariant,
                      showBorder: true,
                      showPdfBadge: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        doc.title,
                        style: AppTypography.headlineSm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$pagesText • $sizeText',
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                // Leaves room for the sheet's close button.
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const SizedBox(height: AppSpacing.xs),
            const SizedBox(height: AppSpacing.xs),
            _DocOptionTile(
              icon: Symbols.open_in_new_rounded,
              label: 'Open',
              onTap: () async {
                final NavigatorState nav = Navigator.of(context);
                final BuildContext host = nav.context;
                nav.pop();
                final bool ok = await requireDocumentUnlock(host, ref, doc);
                if (ok && host.mounted) {
                  host.push('${AppRoutes.pageManager}?id=${doc.id}');
                }
              },
            ),
            _DocOptionTile(
              icon: Symbols.edit_rounded,
              label: 'Rename',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                showRenameDialog(nav.context, document: doc);
              },
            ),
            _DocOptionTile(
              icon: Symbols.drive_file_move_rounded,
              label: 'Move to folder',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                MoveToFolderSheet.show(
                  nav.context,
                  documentIds: <String>{doc.id},
                );
              },
            ),
            _DocOptionTile(
              icon: doc.isLocked
                  ? Symbols.lock_open_rounded
                  : Symbols.lock_rounded,
              label: doc.isLocked ? 'Unlock document' : 'Lock document',
              onTap: () async {
                final NavigatorState nav = Navigator.of(context);
                final BuildContext host = nav.context;
                final LibraryStoreNotifier store = ref.read(
                  libraryStoreProvider.notifier,
                );
                if (store.runsHeavyOpsAsync) {
                  nav.pop();
                  showStubNotice(
                    host,
                    StubKind.nativeFeature,
                    doc.isLocked ? 'Unlock document' : 'Lock document',
                  );
                  return;
                }
                final bool hasPin = ref.read(pinVaultProvider).hasPin;
                nav.pop();
                if (!doc.isLocked) {
                  final DocumentLockCapability cap = canLockDocument(
                    hasPin: hasPin,
                  );
                  if (!cap.allowed) {
                    final bool? setup = await ConfirmDialog.show(
                      context: host,
                      title: 'Set up app lock first',
                      message: 'Locked documents need a PIN to open.',
                      confirmLabel: 'Set up',
                      isDestructive: false,
                      cancelLabel: 'Cancel',
                    );
                    if (setup == true && host.mounted) {
                      final bool? done = await host.push<bool>(
                        AppRoutes.pinSetup,
                      );
                      if (done == true && host.mounted) {
                        store.setDocumentLocked(<String>{doc.id}, true);
                        showAppSnackbar(
                          context: host,
                          message: 'Document locked',
                          onUndo: () => store.undoLastAction(),
                        );
                      }
                    }
                    return;
                  }
                  store.setDocumentLocked(<String>{doc.id}, true);
                  if (host.mounted) {
                    showAppSnackbar(
                      context: host,
                      message: 'Document locked',
                      onUndo: () => store.undoLastAction(),
                    );
                  }
                  return;
                }

                if (hasPin) {
                  final bool? verified = await host.push<bool>(
                    AppRoutes.pinVerify,
                  );
                  if (verified != true) return;
                }
                store.setDocumentLocked(<String>{doc.id}, false);
                if (host.mounted) {
                  showAppSnackbar(
                    context: host,
                    message: 'Document unlocked',
                    onUndo: () => store.undoLastAction(),
                  );
                }
              },
            ),
            _DocOptionTile(
              icon: doc.isFavorite
                  ? Symbols.star_border_rounded
                  : Symbols.star_rounded,
              label: doc.isFavorite
                  ? 'Remove from favourites'
                  : 'Add to favourites',
              onTap: () {
                final bool nowFav = ref
                    .read(libraryStoreProvider.notifier)
                    .toggleFavorite(<String>{doc.id});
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
            _DocOptionTile(
              icon: Symbols.content_copy_rounded,
              label: 'Duplicate',
              onTap: () async {
                final LibraryStoreNotifier store = ref.read(
                  libraryStoreProvider.notifier,
                );
                final NavigatorState nav = Navigator.of(context);
                final BuildContext host = nav.context;
                if (!store.runsHeavyOpsAsync) {
                  store.duplicateDocuments(<String>{doc.id});
                  nav.pop();
                  showAppSnackbar(
                    context: host,
                    message: 'Document duplicated',
                  );
                  return;
                }
                nav.pop();
                final List<ScanDocument>?
                created = await runAsyncLibraryOpWithProgress<List<ScanDocument>>(
                  hostContext: host,
                  title: 'Duplicating...',
                  subtitle:
                      '${doc.pageCount} ${doc.pageCount == 1 ? 'page' : 'pages'}',
                  action: (cancelToken) => store.duplicateDocumentsAsync(
                    <String>{doc.id},
                    cancelToken: cancelToken,
                  ),
                );
                if (created == null || created.isEmpty || !host.mounted) return;
                showAppSnackbar(context: host, message: 'Document duplicated');
              },
            ),
            _DocOptionTile(
              icon: Symbols.label_rounded,
              label: 'Edit tags',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                TagPickerSheet.show(nav.context, docIds: <String>{doc.id});
              },
            ),
            _DocOptionTile(
              icon: Symbols.info_rounded,
              label: 'Details',
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                LibraryDocumentDetailsSheet.show(nav.context, document: doc);
              },
            ),
            _DocOptionTile(
              icon: Symbols.ios_share_rounded,
              label: 'Export',
              onTap: () async {
                final NavigatorState nav = Navigator.of(context);
                final BuildContext host = nav.context;
                nav.pop();
                final bool ok = await requireDocumentUnlock(host, ref, doc);
                if (ok && host.mounted) {
                  ExportSheet.openForDocument(
                    host,
                    ref,
                    ids: <String>[doc.id],
                    title: doc.title,
                    pageCount: doc.pageCount,
                  );
                }
              },
            ),
            _DocOptionTile(
              icon: Symbols.delete_rounded,
              label: 'Delete',
              isDestructive: true,
              onTap: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop();
                BulkDeleteDialog.show(
                  nav.context,
                  documentIds: <String>{doc.id},
                  exitSelectionOnDelete: false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DocOptionTile extends StatelessWidget {
  const _DocOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final Color fg = isDestructive
        ? context.docColors.destructive
        : Theme.of(context).colorScheme.onSurface;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: AppSpacing.xs,
      leading: Icon(icon, color: fg),
      title: Text(
        label,
        style: AppTypography.bodyLg.copyWith(
          color: fg,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
