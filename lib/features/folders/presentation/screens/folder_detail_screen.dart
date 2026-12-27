import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/dual_pill_fab.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../../core/widgets/selection/selection_top_bar.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/application/selection_provider.dart';
import '../../../home/application/sort_providers.dart';
import '../../../home/domain/sort_option.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';
import '../../../home/presentation/sheets/document_options_sheet.dart';
import '../../../home/presentation/sheets/sort_sheet.dart';
import '../../../home/presentation/widgets/home_folders_section.dart';
import '../../../home/presentation/widgets/library_selection_bar.dart';
import '../dialogs/delete_folder_dialog.dart';
import '../dialogs/rename_folder_dialog.dart';
import '../sheets/folder_options_sheet.dart';
import '../widgets/folder_documents_slivers.dart';
import '../widgets/folder_empty_view.dart';
import '../../../../core/widgets/navigation/folder_path_bar.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../settings/domain/app_settings.dart';

/// Screen displaying the folders and documents within a folder, with search,
/// sort, view mode toggle, selection mode, options sheet, and empty state.
class FolderDetailScreen extends ConsumerStatefulWidget {
  const FolderDetailScreen({
    super.key,
    required this.folderId,
    this.initialState,
  });

  final String folderId;
  final String? initialState;

  @override
  ConsumerState<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends ConsumerState<FolderDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
  }

  void _applyInitialState() {
    if (!mounted) return;
    final LibraryState library = ref.read(libraryStoreProvider);
    final ScanFolder? folder = _resolveFolder(library);
    if (folder == null) return;
    final List<ScanDocument> docs = library.documentsInFolder(folder.id);
    final int count = library.folderItemCount(folder.id);

    switch (widget.initialState) {
      case 'options':
        FolderOptionsSheet.show(
          context,
          folder: folder,
          itemCount: count,
          onSelectItems: () => ref.read(selectionProvider.notifier).start(),
          onFolderDeleted: _handleDeleted,
        );
        break;
      case 'rename':
        RenameFolderDialog.show(context, folder: folder);
        break;
      case 'delete':
        DeleteFolderDialog.show(
          context,
          folder: folder,
          itemCount: library.documentsBelow(folder.id),
        ).then((bool deleted) {
          if (deleted && mounted) _handleDeleted();
        });
        break;
      case 'sort':
        SortSheet.showForFolder(context, ref);
        break;
      case 'selecting':
        ref
            .read(selectionProvider.notifier)
            .setSelected(docs.take(2).map((d) => d.id));
        break;
      default:
        break;
    }
  }

  void _handleDeleted() {
    ref.read(selectionProvider.notifier).clear();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  /// Opens a folder on the path above this one, so that Back walks up.
  void _openAbove(ScanFolder target) {
    ref.read(selectionProvider.notifier).clear();
    final List<ScanFolder> path = ref
        .read(libraryStoreProvider)
        .folderPath(target.id);
    final GoRouter router = GoRouter.of(context)..go(AppRoutes.home);
    for (final ScanFolder f in path) {
      router.push(AppRoutes.folderDetailPath(f.id));
    }
  }

  ScanFolder? _resolveFolder(LibraryState library) {
    return library.folderById(widget.folderId);
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(folderSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final SelectionState selection = ref.watch(selectionProvider);
    final DocColors docColors = context.docColors;
    if (library.isLoading && widget.initialState != 'empty') {
      return const Scaffold(
        appBar: BackTitleBar(title: 'Folder'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final ScanFolder? folder = _resolveFolder(library);

    if (folder == null) {
      return Scaffold(
        appBar: const BackTitleBar(title: 'Folder'),
        body: Center(
          child: Text('Folder not found', style: AppTypography.bodyMd),
        ),
      );
    }

    final (Color accent, _) = FolderStyleTokens.resolveColors(
      folder.categoryColorKey,
      docColors,
    );
    final bool showPath = ref.watch(
      settingsProvider.select((AppSettings s) => s.folderNavigationPath),
    );
    final bool forceEmpty = widget.initialState == 'empty';
    final List<ScanDocument> rawDocs = forceEmpty
        ? const <ScanDocument>[]
        : library.documentsInFolder(folder.id);
    final List<ScanDocument> docs = sortDocuments(rawDocs, sortOption);
    final List<ScanFolder> inside = forceEmpty
        ? const <ScanFolder>[]
        : library
              .foldersIn(folder.id)
              .map(
                (ScanFolder f) =>
                    f.copyWith(itemCount: library.folderItemCount(f.id)),
              )
              .toList();
    final int count = docs.length + inside.length;
    final Widget folders = HomeFoldersSection(
      folders: inside,
      parentId: folder.id,
    );
    final bool isSelecting = selection.isSelecting && docs.isNotEmpty;
    final bool allSelected =
        docs.isNotEmpty &&
        docs.every((d) => selection.selectedIds.contains(d.id));

    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop && isSelecting) {
          ref.read(selectionProvider.notifier).clear();
        } else if (didPop && selection.isSelecting) {
          ref.read(selectionProvider.notifier).clear();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: isSelecting
            ? SelectionTopBar(
                selectedCount: selection.count,
                allSelected: allSelected,
                onClose: () => ref.read(selectionProvider.notifier).clear(),
                onSelectAll: () => ref
                    .read(selectionProvider.notifier)
                    .selectAll(docs.map((d) => d.id)),
              )
            : BackTitleBar(
                title: folder.name,
                subtitle: '$count ${count == 1 ? 'item' : 'items'}',
                titleLeading: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                onBack: () {
                  ref.read(selectionProvider.notifier).clear();
                  Navigator.of(context).maybePop();
                },
                actions: <Widget>[
                  IconCircleButton(
                    icon: const Icon(Symbols.search_rounded),
                    tooltip: 'Search folder',
                    onPressed: () => context.push(
                      '${AppRoutes.search}?folder=${Uri.encodeComponent(folder.id)}',
                    ),
                  ),
                  IconCircleButton(
                    icon: const Icon(Symbols.more_vert_rounded),
                    tooltip: 'Folder options',
                    onPressed: () => FolderOptionsSheet.show(
                      context,
                      folder: folder,
                      itemCount: count,
                      onSelectItems: () =>
                          ref.read(selectionProvider.notifier).start(),
                      onFolderDeleted: _handleDeleted,
                    ),
                  ),
                ],
              ),
        body: Column(
          children: <Widget>[
            if (showPath && !isSelecting)
              FolderPathBar(
                steps: <FolderPathStep>[
                  FolderPathStep(
                    label: 'Home',
                    onTap: () {
                      ref.read(selectionProvider.notifier).clear();
                      context.go(AppRoutes.home);
                    },
                  ),
                  for (final ScanFolder f in library.folderPath(folder.id))
                    FolderPathStep(
                      label: f.name,
                      onTap: f.id == folder.id ? null : () => _openAbove(f),
                    ),
                ],
              ),
            Expanded(
              child: Stack(
                children: <Widget>[
                  if (count == 0)
                    Positioned.fill(
                      child: Column(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.screenMargin,
                            ),
                            child: folders,
                          ),
                          Expanded(child: FolderEmptyView(folder: folder)),
                        ],
                      ),
                    )
                  else
                    Positioned.fill(
                      child: CustomScrollView(
                        slivers: <Widget>[
                          if (!isSelecting)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.screenMargin,
                                0,
                                AppSpacing.screenMargin,
                                docs.isEmpty ? 108 : 0,
                              ),
                              sliver: SliverToBoxAdapter(child: folders),
                            ),
                          if (!isSelecting && docs.isNotEmpty)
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
                            onToggleSelectDoc: (doc) => ref
                                .read(selectionProvider.notifier)
                                .toggle(doc.id),
                            onLongPressDoc: (doc) => ref
                                .read(selectionProvider.notifier)
                                .start(doc.id),
                            onMoreTap: (doc) => DocumentOptionsSheet.show(
                              context,
                              document: doc,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isSelecting)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: LibrarySelectionBar(
                        selectedIds: selection.selectedIds,
                      ),
                    )
                  else if (count > 0)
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
                              onCameraTap: () => context.push(
                                '${AppRoutes.camera}?folder=${widget.folderId}',
                              ),
                              onPlusTap: () => AddDocumentSheet.show(
                                context,
                                folderId: widget.folderId,
                              ),
                            ),
                          ),
                        ),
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
