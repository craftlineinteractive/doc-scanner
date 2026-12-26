import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/selection/selection_top_bar.dart';
import '../../../folders/presentation/widgets/folder_documents_slivers.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/application/selection_provider.dart';
import '../../../home/application/sort_providers.dart';
import '../../../home/domain/sort_option.dart';
import '../../../home/presentation/sheets/document_options_sheet.dart';
import '../../../home/presentation/sheets/sort_sheet.dart';
import '../../../home/presentation/widgets/library_selection_bar.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';
import '../../domain/favourites_rules.dart';

/// Screen listing all starred documents across folders and root.
class FavouritesScreen extends ConsumerStatefulWidget {
  const FavouritesScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends ConsumerState<FavouritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialState == 'selecting') {
        final List<ScanDocument> favs = _getFavourites();
        if (favs.isNotEmpty) {
          ref
              .read(selectionProvider.notifier)
              .setSelected(favs.take(1).map((ScanDocument d) => d.id));
        }
      }
    });
  }

  List<ScanDocument> _getFavourites() {
    final LibraryState library = ref.read(libraryStoreProvider);
    final SortOption sort = ref.read(folderSortProvider);
    final List<ScanDocument> favs = favouriteDocuments<ScanDocument>(
      library.documents,
      isFavorite: (ScanDocument d) => d.isFavorite,
      modifiedAt: (ScanDocument d) => d.modifiedAt,
    );
    if (sort == SortOption.dateNewest) return favs;
    return sortDocuments(favs, sort);
  }

  void _unfavourite(ScanDocument doc) {
    final LibraryStoreNotifier store = ref.read(libraryStoreProvider.notifier);
    store.toggleFavorite(<String>{doc.id});
    showAppSnackbar(
      context: context,
      message: 'Removed from favourites',
      onUndo: () => store.toggleFavorite(<String>{doc.id}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(folderSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final SelectionState selection = ref.watch(selectionProvider);
    final bool showTags = ref.watch(settingsProvider.select((s) => s.tags));
    final List<Tag> allTags = ref.watch(tagsStoreProvider).tags;
    final Map<String, Tag> tagsById = <String, Tag>{
      for (final Tag t in allTags) t.id: t,
    };

    final bool forceEmpty = widget.initialState == 'empty';
    final List<ScanDocument> rawFavs = forceEmpty
        ? const <ScanDocument>[]
        : favouriteDocuments<ScanDocument>(
            library.documents,
            isFavorite: (ScanDocument d) => d.isFavorite,
            modifiedAt: (ScanDocument d) => d.modifiedAt,
          );
    final List<ScanDocument> docs = sortOption == SortOption.dateNewest
        ? rawFavs
        : sortDocuments(rawFavs, sortOption);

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
                title: 'Favourites',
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
            if (library.isLoading && widget.initialState != 'empty')
              const Positioned.fill(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (docs.isEmpty)
              Positioned.fill(
                child: Center(
                  child: EmptyState(
                    showScanHints: false,
                    illustration: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: docColors.goldTint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Symbols.star_rounded,
                        size: 40,
                        color: docColors.gold,
                      ),
                    ),
                    title: 'No favourites yet',
                    description:
                        'Star important documents to keep them one tap away.',
                    action: PrimaryButton(
                      label: 'Go to documents',
                      onPressed: () => context.go(AppRoutes.home),
                    ),
                  ),
                ),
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
                                SortSheet.showForFolder(context, ref),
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
                      onFavoriteTap: _unfavourite,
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
              ),
          ],
        ),
      ),
    );
  }
}
