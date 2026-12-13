import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../tags/presentation/sheets/tag_picker_sheet.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';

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
          onTap: () {
            ref
                .read(libraryStoreProvider.notifier)
                .duplicateDocuments(selectedIds);
            ref.read(selectionProvider.notifier).clear();
            final NavigatorState nav = Navigator.of(context);
            nav.pop();
            showAppSnackbar(
              context: nav.context,
              message: selectedIds.length == 1
                  ? 'Document duplicated'
                  : '${selectedIds.length} documents duplicated',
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
            Symbols.ios_share_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          title: Text(
            'Export',
            style: AppTypography.bodyLg.copyWith(fontWeight: FontWeight.w500),
          ),
          onTap: () {
            final int totalPages = selectedDocs.fold<int>(
              0,
              (int sum, ScanDocument d) => sum + d.pageCount,
            );
            final String title = selectedDocs.length == 1
                ? selectedDocs.first.title
                : 'Selected_Documents';
            final NavigatorState nav = Navigator.of(context);
            nav.pop();
            ExportSheet.openForDocument(
              nav.context,
              ref,
              title: title,
              pageCount: totalPages > 0 ? totalPages : 1,
            );
          },
        ),
      ],
    );
  }
}
