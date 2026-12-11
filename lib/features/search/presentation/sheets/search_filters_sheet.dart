import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/radio_dialog.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/search_providers.dart';
import '../../domain/search_scope.dart';

/// Scrollable filter & sort configuration sheet for Global Search.
class SearchFiltersSheet extends ConsumerStatefulWidget {
  const SearchFiltersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SearchFiltersSheet(),
    );
  }

  @override
  ConsumerState<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends ConsumerState<SearchFiltersSheet> {
  late SearchTypeFilter _type;
  late SearchDateFilter _date;
  late SearchSort _sort;
  String? _folderId;

  @override
  void initState() {
    super.initState();
    final SearchQuery current = ref.read(searchProvider).query;
    _type = current.type;
    _date = current.date;
    _sort = current.sort;
    _folderId = current.folderId;
  }

  void _resetDraft() {
    setState(() {
      _type = SearchTypeFilter.all;
      _date = SearchDateFilter.anyTime;
      _sort = SearchSort.relevance;
      _folderId = null;
    });
  }

  Future<void> _pickFolder(List<ScanFolder> folders) async {
    const String allKey = '__all__';
    final List<String> options = <String>[
      allKey,
      for (final ScanFolder f in folders) f.id,
    ];
    final Map<String, String> labels = <String, String>{
      allKey: 'All folders',
      for (final ScanFolder f in folders) f.id: f.name,
    };

    final String? chosen = await RadioDialog.show<String>(
      context: context,
      title: 'Select folder',
      options: options,
      initialValue: _folderId ?? allKey,
      optionLabels: labels,
    );
    if (chosen != null && mounted) {
      setState(() => _folderId = chosen == allKey ? null : chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ScanFolder> folders = ref.watch(searchFoldersProvider);
    final String selectedFolderLabel = _folderId == null
        ? 'All folders'
        : folders
              .firstWhere(
                (ScanFolder f) => f.id == _folderId,
                orElse: () => folders.first,
              )
              .name;

    return AppBottomSheet(
      title: 'Filters',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _sectionLabel(context, 'TYPE'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children:
                  <MapEntry<SearchTypeFilter, String>>[
                    const MapEntry(SearchTypeFilter.documents, 'Documents'),
                    const MapEntry(SearchTypeFilter.folders, 'Folders'),
                    const MapEntry(SearchTypeFilter.idCards, 'ID Cards'),
                    const MapEntry(
                      SearchTypeFilter.textMatches,
                      'Text matches',
                    ),
                  ].map((MapEntry<SearchTypeFilter, String> entry) {
                    final bool selected = _type == entry.key;
                    return _SheetChip(
                      label: entry.value,
                      selected: selected,
                      onTap: () => setState(() {
                        _type = selected ? SearchTypeFilter.all : entry.key;
                      }),
                    );
                  }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionLabel(context, 'FOLDER'),
            const SizedBox(height: AppSpacing.xs),
            SettingsTile(
              title: 'Folder',
              valueText: selectedFolderLabel,
              icon: const Icon(Symbols.folder_rounded),
              onTap: () => _pickFolder(folders),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionLabel(context, 'DATE'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children:
                  <MapEntry<SearchDateFilter, String>>[
                    const MapEntry(SearchDateFilter.anyTime, 'Any time'),
                    const MapEntry(SearchDateFilter.today, 'Today'),
                    const MapEntry(SearchDateFilter.last7Days, 'Last 7 days'),
                    const MapEntry(SearchDateFilter.last30Days, 'Last 30 days'),
                  ].map((MapEntry<SearchDateFilter, String> entry) {
                    return _SheetChip(
                      label: entry.value,
                      selected: _date == entry.key,
                      onTap: () => setState(() => _date = entry.key),
                    );
                  }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),

            _sectionLabel(context, 'SORT BY'),
            const SizedBox(height: AppSpacing.xs),
            for (final MapEntry<SearchSort, String> entry
                in const <MapEntry<SearchSort, String>>[
                  MapEntry(SearchSort.relevance, 'Relevance'),
                  MapEntry(SearchSort.newest, 'Newest'),
                  MapEntry(SearchSort.oldest, 'Oldest'),
                  MapEntry(SearchSort.nameAsc, 'Name A-Z'),
                ])
              RadioTile<SearchSort>(
                value: entry.key,
                groupValue: _sort,
                title: entry.value,
                onChanged: (SearchSort? val) {
                  if (val != null) setState(() => _sort = val);
                },
              ),
            const SizedBox(height: AppSpacing.md),

            Row(
              children: <Widget>[
                TextActionButton(label: 'Reset', onPressed: _resetDraft),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: PrimaryButton(
                    label: 'Apply',
                    onPressed: () {
                      ref
                          .read(searchProvider.notifier)
                          .applyFilters(
                            type: _type,
                            date: _date,
                            sort: _sort,
                            folderId: _folderId,
                          );
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: AppTypography.labelSm.copyWith(
        color: AppColors.textMuted,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: docColors.primaryTint,
      backgroundColor: Theme.of(context).cardTheme.color,
      side: BorderSide(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : docColors.hairline,
      ),
      labelStyle: AppTypography.labelMd.copyWith(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.roundedPill),
    );
  }
}
