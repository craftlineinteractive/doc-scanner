import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/dual_pill_fab.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/connectivity_banner.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/skeletons.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/navigation/app_top_bar.dart';
import '../../../../core/widgets/selection/selection_top_bar.dart';
import '../../../drawer/presentation/widgets/app_drawer.dart';
import '../../../folders/presentation/sheets/new_folder_sheet.dart';
import '../../../library/domain/favourites_rules.dart';
import '../../../library/domain/home_sections.dart';
import '../../../library/presentation/sheets/document_details_sheet.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../settings/domain/app_settings.dart';
import '../../../settings/presentation/sheets/to_email_sheet.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../tags/application/tags_store.dart';
import '../../../tags/domain/tag.dart';
import '../../../tags/domain/tag_rules.dart';
import '../../../tags/presentation/sheets/tag_picker_sheet.dart';
import '../../application/home_providers.dart';
import '../../application/library_store.dart';
import '../../application/selection_provider.dart';
import '../../application/sort_providers.dart';
import '../../domain/sort_option.dart';
import '../dialogs/bulk_delete_dialog.dart';
import '../dialogs/merge_dialog.dart';
import '../sheets/add_document_sheet.dart';
import '../sheets/document_options_sheet.dart';
import '../sheets/home_overflow_menu.dart';
import '../sheets/move_to_folder_sheet.dart';
import '../sheets/sort_sheet.dart';
import '../widgets/home_documents_section.dart';
import '../widgets/home_favourites_row.dart';
import '../widgets/home_folders_section.dart';
import '../widgets/home_tags_row.dart';
import '../widgets/home_tools_row.dart';
import '../widgets/library_selection_bar.dart';

/// Primary landing screen featuring folder categories, document collection,
/// edge OCR status, multi-selection actions, and floating dual action pill.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.initialShowOverflowMenu = false,
    this.initialShowImportExpanded = false,
    this.initialShowAddSheet = false,
    this.initialState,
  });

  final bool initialShowOverflowMenu;
  final bool initialShowImportExpanded;
  final bool initialShowAddSheet;
  final String? initialState;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDrawerOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
  }

  void _applyInitialState() {
    if (!mounted) return;
    if (widget.initialShowAddSheet) {
      AddDocumentSheet.show(context);
      return;
    }
    if (widget.initialShowOverflowMenu) {
      HomeOverflowMenu.show(
        context: context,
        initialImportExpanded: widget.initialShowImportExpanded,
      );
      return;
    }
    final List<ScanDocument> rootDocs =
        ref.read(libraryStoreProvider).rootDocuments;
    final List<String> previewIds =
        rootDocs.take(3).map((d) => d.id).toList();

    switch (widget.initialState) {
      case 'selecting':
        ref.read(selectionProvider.notifier).setSelected(previewIds);
        break;
      case 'sort':
        SortSheet.showForHome(context, ref);
        break;
      case 'merge':
        MergeDialog.show(context, documentIds: previewIds);
        break;
      case 'bulkDelete':
        BulkDeleteDialog.show(
          context,
          documentIds: previewIds.toSet(),
        );
        break;
      case 'toast':
        showAppSnackbar(
          context: context,
          message: '3 documents moved to Trash',
          onUndo: () => ref.read(libraryStoreProvider.notifier).undoLastAction(),
        );
        break;
      case 'newFolder':
        NewFolderSheet.show(context);
        break;
      case 'newFolderError':
        NewFolderSheet.show(context, initialDuplicateError: true);
        break;
      case 'move':
        MoveToFolderSheet.show(context, documentIds: previewIds.toSet());
        break;
      case 'docOptions':
        if (rootDocs.isNotEmpty) {
          DocumentOptionsSheet.show(context, document: rootDocs.first);
        }
        break;
      case 'renameDoc':
        if (rootDocs.isNotEmpty) {
          DocumentOptionsSheet.showRenameDialog(
            context,
            document: rootDocs.first,
          );
        }
        break;
      case 'tagPickerSingle':
        if (rootDocs.isNotEmpty) {
          TagPickerSheet.show(context, docIds: <String>{rootDocs.first.id});
        }
        break;
      case 'tagPickerMulti':
        TagPickerSheet.show(context, docIds: previewIds.toSet());
        break;
      case 'tagPickerSearch':
        if (rootDocs.isNotEmpty) {
          TagPickerSheet.show(
            context,
            docIds: <String>{rootDocs.first.id},
            initialSearch: 'Tax',
          );
        }
        break;
      case 'details':
        if (rootDocs.isNotEmpty) {
          LibraryDocumentDetailsSheet.show(context, document: rootDocs.first);
        }
        break;
      case 'toEmail':
        if (rootDocs.isNotEmpty) {
          ToEmailSheet.show(
            context,
            documentTitle: rootDocs.first.title,
            sizeMb: rootDocs.first.sizeMb,
          );
        }
        break;
      case 'toEmailLarge':
        if (rootDocs.isNotEmpty) {
          ToEmailSheet.show(
            context,
            documentTitle: rootDocs.first.title,
            sizeMb: 24.5,
          );
        }
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      settingsProvider.select((AppSettings s) => s.tags),
      (bool? prev, bool next) {
        if (prev == true && !next && ref.read(homeTagFilterProvider) != null) {
          ref.read(homeTagFilterProvider.notifier).clear();
        }
      },
    );

    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(homeSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final SelectionState selection = ref.watch(selectionProvider);
    final AppSettings settings = ref.watch(settingsProvider);
    final List<Tag> allTags = ref.watch(tagsStoreProvider).tags;
    final String? activeTagId = settings.tags
        ? ref.watch(homeTagFilterProvider)
        : null;
    final DocColors docColors = context.docColors;
    final List<ScanFolder> folders = library.foldersWithDerivedCounts;
    final List<ScanDocument> sortedRoot = sortDocuments(
      library.rootDocuments,
      sortOption,
    );
    final Map<String, Tag> tagsById = <String, Tag>{
      for (final Tag t in allTags) t.id: t,
    };
    final Tag? activeTag = activeTagId == null ? null : tagsById[activeTagId];
    final List<ScanDocument> filteredDocs = activeTag == null
        ? sortedRoot
        : filterByTag<ScanDocument>(
            library.documents,
            (ScanDocument d) => d.tagIds,
            activeTag.id,
          );
    final HomeSectionConfig sectionConfig = HomeSectionConfig(
      toolsShortcut: settings.toolsShortcut,
      tags: settings.tags,
      favouriteDocuments: settings.favouriteDocuments,
      recentDocuments: settings.recentDocuments,
      recentOnHomeCount: settings.recentOnHomeCount,
    );
    final List<ScanDocument> favs = favouriteDocuments<ScanDocument>(
      library.documents,
      isFavorite: (ScanDocument d) => d.isFavorite,
      modifiedAt: (ScanDocument d) => d.modifiedAt,
    );
    final HomeDocumentsSlice docSlice = computeHomeDocumentsSlice(
      config: sectionConfig,
      totalCount: filteredDocs.length,
    );
    final List<ScanDocument> documents = docSlice.hidden
        ? const <ScanDocument>[]
        : filteredDocs.take(docSlice.visibleCount).toList();
    final List<HomeSectionType> sections = buildHomeSections(
      config: sectionConfig,
      favouriteCount: favs.length,
    );
    final bool isEmpty = folders.isEmpty && library.rootDocuments.isEmpty;
    final bool isSelecting = selection.isSelecting && documents.isNotEmpty;
    final bool allSelected =
        documents.isNotEmpty &&
        documents.every((d) => selection.selectedIds.contains(d.id));

    final bool isHomeLoading =
        library.isLoading || ref.watch(homeLoadingProvider);

    return PopScope(
      canPop: !isSelecting && !_isDrawerOpen,
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop) return;
        if (_isDrawerOpen) {
          _scaffoldKey.currentState?.closeDrawer();
        } else if (isSelecting) {
          ref.read(selectionProvider.notifier).clear();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        drawer: isSelecting ? null : const AppDrawer(),
        onDrawerChanged: (bool isOpen) {
          if (_isDrawerOpen != isOpen) {
            setState(() => _isDrawerOpen = isOpen);
          }
        },
        appBar: isSelecting
            ? SelectionTopBar(
                selectedCount: selection.count,
                allSelected: allSelected,
                onClose: () => ref.read(selectionProvider.notifier).clear(),
                onSelectAll: () => ref
                    .read(selectionProvider.notifier)
                    .selectAll(documents.map((d) => d.id)),
              )
            : AppTopBar(
                title: AppStrings.appName,
                onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                onAvatarTap: () => _scaffoldKey.currentState?.openDrawer(),
                onProTap: () => context.push(AppRoutes.premium),
                onSearchTap: () => context.push(AppRoutes.search),
                onMoreTap: () => HomeOverflowMenu.show(context: context),
              ),
        body: Column(
          children: <Widget>[
            if (!isSelecting) const ConnectivityBanner(),
            Expanded(
              child: isHomeLoading
                  ? const HomeSkeleton()
                  : Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: isEmpty
                  ? EmptyState(
                      title: AppStrings.scanFirstDoc,
                      description:
                          'Digitize receipts, ID cards, notes, or import existing files effortlessly.',
                      onCameraHintTap: () => context.push(AppRoutes.camera),
                      onPlusHintTap: () => AddDocumentSheet.show(context),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        AppSpacing.md,
                        AppSpacing.screenMargin,
                        AppSpacing.bottomListPadding,
                      ),
                      children: <Widget>[
                        if (!isSelecting) ...<Widget>[
                          AppSearchField(
                            hintText: AppStrings.searchHint,
                            readOnly: true,
                            onTap: () => context.push(AppRoutes.search),
                            onFilterTap: () =>
                                context.push('${AppRoutes.search}?state=filters'),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          for (final HomeSectionType sec
                              in sections) ...<Widget>[
                            if (sec == HomeSectionType.banner) ...<Widget>[
                              InfoBanner(
                                title: AppStrings.edgeOcrActive,
                                subtitle: AppStrings.edgeOcrSubtitle,
                                icon: const Icon(
                                  Symbols.auto_read_play_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                trailingChip: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: docColors.successTint,
                                    borderRadius: AppRadii.roundedPill,
                                  ),
                                  child: Text(
                                    AppStrings.onDeviceBadge,
                                    style: AppTypography.labelSm.copyWith(
                                      color: docColors.success,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ] else if (sec == HomeSectionType.tools) ...<Widget>[
                              const HomeToolsRow(),
                              const SizedBox(height: AppSpacing.lg),
                            ] else if (sec == HomeSectionType.tags) ...<Widget>[
                              const HomeTagsRow(),
                              const SizedBox(height: AppSpacing.lg),
                            ] else if (sec ==
                                HomeSectionType.favourites) ...<Widget>[
                              HomeFavouritesRow(favourites: favs),
                              const SizedBox(height: AppSpacing.lg),
                            ] else if (sec ==
                                HomeSectionType.folders) ...<Widget>[
                              HomeFoldersSection(folders: folders),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                          ],
                        ],
                        HomeDocumentsSection(
                          documents: documents,
                          viewMode: viewMode,
                          isSelecting: isSelecting,
                          selectedIds: selection.selectedIds,
                          showTags: settings.tags,
                          tagsById: tagsById,
                          activeTag: activeTag,
                          onClearTagFilter: () =>
                              ref.read(homeTagFilterProvider.notifier).clear(),
                          recentHidden: docSlice.hidden,
                          onShowRecent: () => ref
                              .read(settingsProvider.notifier)
                              .setRecentDocuments(true),
                          totalCount: filteredDocs.length,
                          onViewAll: () =>
                              context.push(AppRoutes.allDocuments),
                          onToggleSelectDoc: (doc) =>
                              ref.read(selectionProvider.notifier).toggle(doc.id),
                          onLongPressDoc: (doc) =>
                              ref.read(selectionProvider.notifier).start(doc.id),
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
                bottom: AppSpacing.screenMargin + 8,
                right: AppSpacing.screenMargin,
                child: DualPillFab(
                  onCameraTap: () => context.push(AppRoutes.camera),
                  onPlusTap: () => AddDocumentSheet.show(context),
                ),
              ),
          ],
        ),
            ),
          ],
        ),
      ),
    );
  }
}
