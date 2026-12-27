import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../folders/presentation/sheets/new_folder_sheet.dart';
import '../../application/library_store.dart';
import '../widgets/destination_folder_row.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../application/home_providers.dart';

const String _rootLocationKey = '__root__';

/// Tall bottom sheet for moving documents, or one folder, to root or a folder.
class MoveToFolderSheet extends ConsumerStatefulWidget {
  const MoveToFolderSheet({
    super.key,
    this.documentIds = const <String>{},
    this.folder,
    this.onMoved,
  });

  final Set<String> documentIds;

  /// The folder to move instead of documents.
  final ScanFolder? folder;
  final VoidCallback? onMoved;

  static Future<bool?> show(
    BuildContext context, {
    required Set<String> documentIds,
    VoidCallback? onMoved,
  }) {
    return AppBottomSheet.show<bool>(
      context: context,
      title: 'Move to folder',
      child: MoveToFolderSheet(documentIds: documentIds, onMoved: onMoved),
    );
  }

  static Future<bool?> showForFolder(BuildContext context, ScanFolder folder) =>
      AppBottomSheet.show<bool>(
        context: context,
        title: "Move '${folder.name}'",
        child: MoveToFolderSheet(folder: folder),
      );

  @override
  ConsumerState<MoveToFolderSheet> createState() => _MoveToFolderSheetState();
}

class _MoveToFolderSheetState extends ConsumerState<MoveToFolderSheet> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedKey;
  String? _singleCurrentKey;
  String? _problem;

  String get _rootName => widget.folder == null ? 'Uncategorized' : 'Home';

  void _select(String key) => setState(() {
    _selectedKey = key;
    _problem = null;
  });

  @override
  void initState() {
    super.initState();
    final LibraryState library = ref.read(libraryStoreProvider);
    final ScanFolder? moving = widget.folder;
    final Set<String> origins = moving != null
        ? <String>{moving.parentId ?? _rootLocationKey}
        : library.documents
              .where((ScanDocument d) => widget.documentIds.contains(d.id))
              .map((ScanDocument d) => d.folderId ?? _rootLocationKey)
              .toSet();
    if (origins.length == 1) {
      _singleCurrentKey = origins.first;
      _selectedKey = origins.first;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openNewFolder() async {
    final ScanFolder? created = await NewFolderSheet.show(context);
    if (created != null && mounted) {
      setState(() => _selectedKey = created.id);
    }
  }

  void _commitMove(LibraryState library) {
    final String? chosenKey = _selectedKey;
    if (chosenKey == null) return;
    final String? targetFolderId = chosenKey == _rootLocationKey
        ? null
        : chosenKey;
    final String destinationName = targetFolderId == null
        ? _rootName
        : (library.folderById(targetFolderId)?.name ?? 'Folder');

    final LibraryStoreNotifier store = ref.read(libraryStoreProvider.notifier);
    final ScanFolder? moving = widget.folder;
    if (moving != null) {
      try {
        store.moveFolder(moving.id, targetFolderId);
      } on AppException catch (e) {
        setState(() => _problem = userMessage(e.failure).body);
        return;
      }
    } else {
      store.moveDocuments(widget.documentIds, targetFolderId);
    }
    widget.onMoved?.call();

    final int count = widget.documentIds.length;
    final NavigatorState nav = Navigator.of(context);
    nav.pop(true);
    showAppSnackbar(
      context: nav.context,
      message: moving != null
          ? "Moved '${moving.name}' to $destinationName"
          : 'Moved $count ${count == 1 ? 'document' : 'documents'} to $destinationName',
      onUndo: () => store.undoLastAction(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final DocColors docColors = context.docColors;
    final String query = _searchController.text.trim().toLowerCase();
    final Set<String> notInto = widget.folder == null
        ? const <String>{}
        : library.withFoldersInside(widget.folder!.id);
    final List<(int, ScanFolder)> folders = <(int, ScanFolder)>[
      for (final (int depth, ScanFolder f) in _tree(library, null, 0))
        if (!notInto.contains(f.id) && f.name.toLowerCase().contains(query))
          (query.isEmpty ? depth : 0, f),
    ];
    final bool showRoot = _rootName.toLowerCase().contains(query);
    final bool canMove =
        _selectedKey != null && _selectedKey != _singleCurrentKey;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppSearchField(
              controller: _searchController,
              hintText: 'Search folders',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedInput,
                ),
                child: Icon(
                  Symbols.add_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(
                'New folder',
                style: AppTypography.bodyLg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              onTap: _openNewFolder,
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: <Widget>[
                  if (showRoot)
                    DestinationFolderRow(
                      icon: Symbols.folder_open_rounded,
                      accentColor: context.mutedText,
                      tintColor: docColors.surfaceSubdued,
                      title: _rootName,
                      subtitle: widget.folder == null
                          ? '${library.rootDocuments.length} items'
                          : 'Not inside a folder',
                      isCurrent: _singleCurrentKey == _rootLocationKey,
                      isSelected: _selectedKey == _rootLocationKey,
                      onTap: () => _select(_rootLocationKey),
                    ),
                  for (final (int depth, ScanFolder folder) in folders)
                    Padding(
                      // Deeper than three steps there is no room for more.
                      padding: EdgeInsets.only(
                        left: AppSpacing.lg * (depth > 3 ? 3 : depth),
                      ),
                      child: _buildFolderRow(library, folder, docColors),
                    ),
                ],
              ),
            ),
            if (_problem != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _problem!,
                    style: AppTypography.bodySm.copyWith(
                      color: docColors.destructive,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    label: AppStrings.cancel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: 'Move',
                    onPressed: canMove ? () => _commitMove(library) : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Every folder below its own parent, with its depth.
  Iterable<(int, ScanFolder)> _tree(
    LibraryState library,
    String? parentId,
    int depth,
  ) sync* {
    for (final ScanFolder f in library.foldersIn(parentId)) {
      yield (depth, f);
      yield* _tree(library, f.id, depth + 1);
    }
  }

  Widget _buildFolderRow(
    LibraryState library,
    ScanFolder folder,
    DocColors docColors,
  ) {
    final (Color accent, Color tint) = FolderStyleTokens.resolveColors(
      folder.categoryColorKey,
      docColors,
    );
    return DestinationFolderRow(
      icon: folder.icon,
      accentColor: accent,
      tintColor: tint,
      title: folder.name,
      subtitle:
          // Found by name, it needs to say where it is.
          (_searchController.text.trim().isNotEmpty && folder.parentId != null
              ? '${library.folderPathLabel(folder.parentId!)} · '
              : '') +
          ref
              .watch(appDateFormatterProvider)
              .folderSummary(
                itemCount: library.folderItemCount(folder.id),
                lastModified: folder.lastModified,
                now: ref.watch(libraryClockProvider)(),
              ),
      isCurrent: _singleCurrentKey == folder.id,
      isSelected: _selectedKey == folder.id,
      onTap: () => _select(folder.id),
    );
  }
}
