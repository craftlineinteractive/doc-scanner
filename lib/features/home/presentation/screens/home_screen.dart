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
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/navigation/app_top_bar.dart';
import '../../../drawer/presentation/widgets/app_drawer.dart';
import '../../application/home_providers.dart';
import '../../application/library_store.dart';
import '../../application/sort_providers.dart';
import '../../domain/sort_option.dart';
import '../sheets/add_document_sheet.dart';
import '../sheets/home_overflow_menu.dart';
import '../widgets/home_documents_section.dart';
import '../widgets/home_folders_section.dart';

/// Primary landing screen of Doc Scanner featuring folder categories,
/// document list/grid collection, edge OCR status, and floating dual action pill.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.initialShowOverflowMenu = false,
    this.initialShowImportExpanded = false,
    this.initialShowAddSheet = false,
  });

  final bool initialShowOverflowMenu;
  final bool initialShowImportExpanded;
  final bool initialShowAddSheet;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialShowAddSheet) {
        _openAddDocumentSheet();
      } else if (widget.initialShowOverflowMenu) {
        _openOverflowMenu(
          initialImportExpanded: widget.initialShowImportExpanded,
        );
      }
    });
  }

  void _openAddDocumentSheet() {
    AddDocumentSheet.show(context);
  }

  void _openOverflowMenu({bool initialImportExpanded = false}) {
    HomeOverflowMenu.show(
      context: context,
      initialImportExpanded: initialImportExpanded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final SortOption sortOption = ref.watch(homeSortProvider);
    final HomeViewMode viewMode = ref.watch(homeViewModeProvider);
    final DocColors docColors = context.docColors;
    final List<ScanFolder> folders = library.foldersWithDerivedCounts;
    final List<ScanDocument> documents = sortDocuments(
      library.rootDocuments,
      sortOption,
    );
    final bool isEmpty = folders.isEmpty && documents.isEmpty;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: const AppDrawer(),
      appBar: AppTopBar(
        title: AppStrings.appName,
        onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
        onAvatarTap: () => _scaffoldKey.currentState?.openDrawer(),
        onProTap: () => context.push(AppRoutes.premium),
        onSearchTap: () => context.push(AppRoutes.search),
        onMoreTap: () => _openOverflowMenu(),
      ),
      body: Stack(
        children: <Widget>[
          // Main scrollable content
          Positioned.fill(
            child: isEmpty
                ? EmptyState(
                    title: AppStrings.scanFirstDoc,
                    description:
                        'Digitize receipts, ID cards, notes, or import existing files effortlessly.',
                    onCameraHintTap: () => context.push(AppRoutes.camera),
                    onPlusHintTap: _openAddDocumentSheet,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenMargin,
                      AppSpacing.md,
                      AppSpacing.screenMargin,
                      AppSpacing.bottomListPadding,
                    ),
                    children: <Widget>[
                      // Search and filter bar
                      AppSearchField(
                        hintText: AppStrings.searchHint,
                        readOnly: true,
                        onTap: () => context.push(AppRoutes.search),
                        onFilterTap: () =>
                            context.push('${AppRoutes.search}?state=filters'),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Edge OCR Info Banner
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

                      // Folders Section
                      HomeFoldersSection(folders: folders),
                      const SizedBox(height: AppSpacing.lg),

                      // Documents Section
                      HomeDocumentsSection(
                        documents: documents,
                        viewMode: viewMode,
                      ),
                    ],
                  ),
          ),

          // Floating Dual Pill FAB at bottom right
          Positioned(
            bottom: AppSpacing.screenMargin + 8,
            right: AppSpacing.screenMargin,
            child: DualPillFab(
              onCameraTap: () => context.push(AppRoutes.camera),
              onPlusTap: _openAddDocumentSheet,
            ),
          ),
        ],
      ),
    );
  }
}
