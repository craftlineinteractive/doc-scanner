import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/dual_pill_fab.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/selection/selection_top_bar.dart';
import '../../../folders/presentation/widgets/folder_documents_slivers.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/application/selection_provider.dart';
import '../../../home/application/sort_providers.dart';
import '../../../home/domain/sort_option.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';
import '../../../home/presentation/sheets/document_options_sheet.dart';
import '../../../home/presentation/sheets/sort_sheet.dart';
import '../../../home/presentation/widgets/library_selection_bar.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';

/// Screen showing all documents across the entire library (root + folders).
class AllDocumentsScreen extends ConsumerWidget {
  const AllDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(homeSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final SelectionState selection = ref.watch(selectionProvider);
    final bool showTags = ref.watch(settingsProvider.select((s) => s.tags));
    final List<Tag> allTags = ref.watch(tagsStoreProvider).tags;
    final Map<String, Tag> tagsById = <String, Tag>{
      for (final Tag t in allTags) t.id: t,
    };

    final List<ScanDocument> docs = sortDocuments(
      library.documents,
      sortOption,
    );
    final bool isSelecting = selection.isSelecting;

    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop && isSelecting) {
          ref.read(selectionProvider.notifier).clear();
        }
      },
      child: Scaffold(
        appBar: isSelecting
            ? SelectionTopBar(
                selectedCount: selection.selectedIds.length,
                allSelected:
                    docs.isNotEmpty &&
                    selection.selectedIds.length == docs.length,
                onClose: () => ref.read(selectionProvider.notifier).clear(),
                onSelectAll: () => ref
                    .read(selectionProvider.notifier)
                    .selectAll(docs.map((ScanDocument d) => d.id)),
              )
            : BackTitleBar(
                large: true,
                title: 'All documents',
                subtitle:
                    '${docs.length} ${docs.length == 1 ? 'document' : 'documents'}',
                onBack: () {
                  ref.read(selectionProvider.notifier).clear();
                  Navigator.of(context).maybePop();
                },
                actions: <Widget>[
                  IconCircleButton(
                    icon: const Icon(Symbols.search_rounded),
                    tooltip: 'Search documents',
                    onPressed: () => context.push(AppRoutes.search),
                  ),
                ],
              ),
        body: Stack(
          children: <Widget>[
            if (library.isLoading)
              const Positioned.fill(
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Positioned.fill(
                child: CustomScrollView(
                  slivers: <Widget>[
                    if (!isSelecting)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenMargin,
                          AppSpacing.md,
                          AppSpacing.screenMargin,
                          AppSpacing.sm,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: FolderControlsRow(
                            sortOption: sortOption,
                            viewMode: viewMode,
                            onSortTap: () =>
                                SortSheet.showForHome(context, ref),
                            onViewModeToggle: () => ref
                                .read(homeViewModeProvider.notifier)
                                .toggle(),
                          ),
                        ),
                      )
                    else
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacing.md),
                      ),
                    FolderDocumentsSliver(
                      docs: docs,
                      viewMode: viewMode,
                      isSelecting: isSelecting,
                      selectedIds: selection.selectedIds,
                      showTags: showTags,
                      tagsById: tagsById,
                      onToggleSelectDoc: (ScanDocument doc) =>
                          ref.read(selectionProvider.notifier).toggle(doc.id),
                      onLongPressDoc: (ScanDocument doc) =>
                          ref.read(selectionProvider.notifier).start(doc.id),
                      onMoreTap: (ScanDocument doc) =>
                          DocumentOptionsSheet.show(context, document: doc),
                    ),
                  ],
                ),
              ),
            if (isSelecting)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LibrarySelectionBar(selectedIds: selection.selectedIds),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Center(
                      child: DualPillFab(
                        onCameraTap: () => context.push(AppRoutes.camera),
                        onPlusTap: () => AddDocumentSheet.show(context),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
