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
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/application/home_providers.dart';
import '../../../home/application/library_store.dart';
import '../../../home/application/sort_providers.dart';
import '../../../home/domain/sort_option.dart';
import '../../../home/presentation/sheets/add_document_sheet.dart';
import '../../../home/presentation/sheets/sort_sheet.dart';
import '../dialogs/delete_folder_dialog.dart';
import '../dialogs/rename_folder_dialog.dart';
import '../sheets/folder_options_sheet.dart';
import '../widgets/folder_documents_slivers.dart';
import '../widgets/folder_empty_view.dart';

/// Screen displaying all documents within a single folder, with search,
/// sort, view mode toggle, options sheet, and empty state.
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
    final ScanFolder? folder = _resolveFolder(ref.read(libraryStoreProvider));
    if (folder == null) return;
    final int count = ref
        .read(libraryStoreProvider)
        .folderItemCount(folder.id);

    switch (widget.initialState) {
      case 'options':
        FolderOptionsSheet.show(
          context,
          folder: folder,
          itemCount: count,
          onFolderDeleted: _handleDeleted,
        );
        break;
      case 'rename':
        RenameFolderDialog.show(context, folder: folder);
        break;
      case 'delete':
        DeleteFolderDialog.show(
          context,
          ref,
          folder: folder,
          itemCount: count,
        ).then((bool deleted) {
          if (deleted && mounted) _handleDeleted();
        });
        break;
      case 'sort':
        SortSheet.showForFolder(context, ref);
        break;
      default:
        break;
    }
  }

  void _handleDeleted() {
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  ScanFolder? _resolveFolder(LibraryState library) {
    return library.folderById(widget.folderId) ??
        (library.folders.isEmpty ? null : library.folders.first);
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(folderSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final DocColors docColors = context.docColors;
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
    final bool forceEmpty = widget.initialState == 'empty';
    final List<ScanDocument> rawDocs = forceEmpty
        ? const <ScanDocument>[]
        : library.documentsInFolder(folder.id);
    final List<ScanDocument> docs = sortDocuments(rawDocs, sortOption);
    final int count = docs.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: folder.name,
        subtitle: '$count ${count == 1 ? 'item' : 'items'}',
        titleLeading: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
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
              onFolderDeleted: _handleDeleted,
            ),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          if (docs.isEmpty)
            Positioned.fill(child: FolderEmptyView(folder: folder))
          else
            Positioned.fill(
              child: CustomScrollView(
                slivers: <Widget>[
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
                        onSortTap: () => SortSheet.showForFolder(context, ref),
                        onViewModeToggle: () =>
                            ref.read(homeViewModeProvider.notifier).toggle(),
                      ),
                    ),
                  ),
                  FolderDocumentsSliver(
                    docs: docs,
                    viewMode: viewMode,
                    onMoreTap: (_) => showAppSnackbar(
                      context: context,
                      message: 'Document options coming next',
                    ),
                  ),
                ],
              ),
            ),
          if (docs.isNotEmpty)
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
    );
  }
}
