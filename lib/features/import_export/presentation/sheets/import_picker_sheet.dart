import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/import_providers.dart';
import '../../domain/import_rules.dart';

class ImportPickerSheet extends ConsumerStatefulWidget {
  const ImportPickerSheet({
    super.key,
    this.initialSelectedIds = const <String>{},
  });

  final Set<String> initialSelectedIds;

  static Future<List<ImportCandidate>?> pick(
    BuildContext context, {
    Set<String> initialSelectedIds = const <String>{},
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<List<ImportCandidate>>(
      context: context,
      title: 'Choose files to import',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: ImportPickerSheet(initialSelectedIds: initialSelectedIds),
      ),
    );
  }

  @override
  ConsumerState<ImportPickerSheet> createState() => _ImportPickerSheetState();
}

class _ImportPickerSheetState extends ConsumerState<ImportPickerSheet> {
  late final Set<String> _selectedIds = Set<String>.from(
    widget.initialSelectedIds,
  );

  @override
  Widget build(BuildContext context) {
    final List<ImportCandidate> all = ref
        .watch(importRepositoryProvider)
        .loadCandidates();
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.65,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: all.isEmpty
                ? const EmptyState(
                    primaryIcon: Symbols.upload_file_rounded,
                    title: 'No files found',
                    description: 'Select files from your device to import.',
                    showScanHints: false,
                  )
                : ListView.separated(
                    itemCount: all.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (BuildContext context, int index) {
                      final ImportCandidate item = all[index];
                      final bool checked = _selectedIds.contains(item.id);
                      return InkWell(
                        borderRadius: AppRadii.roundedCard,
                        onTap: () => setState(() {
                          if (checked) {
                            _selectedIds.remove(item.id);
                          } else {
                            _selectedIds.add(item.id);
                          }
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: checked ? doc.primaryTint : colors.surface,
                            borderRadius: AppRadii.roundedCard,
                            border: Border.all(
                              color: checked ? colors.primary : doc.hairline,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Checkbox(
                                value: checked,
                                onChanged: (_) => setState(() {
                                  if (checked) {
                                    _selectedIds.remove(item.id);
                                  } else {
                                    _selectedIds.add(item.id);
                                  }
                                }),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      item.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.headlineSm.copyWith(
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    Text(
                                      '${item.sizeMb.toStringAsFixed(1)} MB',
                                      style: AppTypography.bodySm.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Import (${_selectedIds.length})',
                  onPressed: _selectedIds.isEmpty
                      ? null
                      : () {
                          final List<ImportCandidate> picked = all
                              .where((c) => _selectedIds.contains(c.id))
                              .toList(growable: false);
                          Navigator.of(context).pop(picked);
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
