import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_source.dart';

/// Tall bottom sheet for picking one or multiple mock PDFs.
class PdfSourcePickerSheet extends ConsumerStatefulWidget {
  const PdfSourcePickerSheet({
    super.key,
    this.multiSelect = false,
    this.alreadySelectedIds = const <String>{},
  });

  final bool multiSelect;
  final Set<String> alreadySelectedIds;

  static Future<PdfSource?> pickSingle(BuildContext context) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<PdfSource>(
      context: context,
      title: 'Choose PDF',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: const PdfSourcePickerSheet(multiSelect: false),
      ),
    );
  }

  static Future<List<PdfSource>?> pickMultiple(
    BuildContext context, {
    Set<String> alreadySelectedIds = const <String>{},
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<List<PdfSource>>(
      context: context,
      title: 'Choose PDF',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: PdfSourcePickerSheet(
          multiSelect: true,
          alreadySelectedIds: alreadySelectedIds,
        ),
      ),
    );
  }

  @override
  ConsumerState<PdfSourcePickerSheet> createState() =>
      _PdfSourcePickerSheetState();
}

class _PdfSourcePickerSheetState extends ConsumerState<PdfSourcePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _pickedIds = <String>{};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<PdfSource> all = ref.read(pdfToolsRepositoryProvider).getSources();
    final Set<String> unlocked = ref.watch(unlockedPdfIdsProvider);
    final String query = _searchController.text.trim().toLowerCase();
    final List<PdfSource> filtered = query.isEmpty
        ? all
        : all
            .where((PdfSource s) => s.name.toLowerCase().contains(query))
            .toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.68,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppSearchField(
            controller: _searchController,
            hintText: 'Search PDFs',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No PDFs found',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: context.docColors.hairline, height: 1),
                    itemBuilder: (BuildContext context, int index) {
                      final PdfSource source = filtered[index];
                      final bool alreadyAdded = widget.alreadySelectedIds
                          .contains(source.id);
                      final bool checked =
                          alreadyAdded || _pickedIds.contains(source.id);
                      final bool locked =
                          source.isEncrypted && !unlocked.contains(source.id);

                      return _PdfPickerRow(
                        source: source,
                        multiSelect: widget.multiSelect,
                        checked: checked,
                        disabled: alreadyAdded,
                        locked: locked,
                        onTap: alreadyAdded
                            ? null
                            : () {
                                if (!widget.multiSelect) {
                                  Navigator.of(context).pop(source);
                                  return;
                                }
                                setState(() {
                                  if (_pickedIds.contains(source.id)) {
                                    _pickedIds.remove(source.id);
                                  } else {
                                    _pickedIds.add(source.id);
                                  }
                                });
                              },
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              TextActionButton(
                label: 'Browse files',
                onPressed: () => showStubNotice(
                  context,
                  StubKind.filePicker,
                  'Browsing files',
                  plural: true,
                ),
              ),
              if (widget.multiSelect)
                SizedBox(
                  width: 150,
                  child: PrimaryButton(
                    label: 'Add (${_pickedIds.length})',
                    onPressed: _pickedIds.isEmpty
                        ? null
                        : () {
                            final List<PdfSource> selected = all
                                .where(
                                  (PdfSource s) => _pickedIds.contains(s.id),
                                )
                                .toList();
                            Navigator.of(context).pop(selected);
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

class _PdfPickerRow extends StatelessWidget {
  const _PdfPickerRow({
    required this.source,
    required this.multiSelect,
    required this.checked,
    required this.disabled,
    required this.locked,
    required this.onTap,
  });

  final PdfSource source;
  final bool multiSelect;
  final bool checked;
  final bool disabled;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      enabled: !disabled,
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: docColors.primaryTint,
          borderRadius: AppRadii.roundedInput,
        ),
        child: Icon(
          locked ? Symbols.lock_rounded : Symbols.picture_as_pdf_rounded,
          color: primary,
          size: 20,
        ),
      ),
      title: Text(
        source.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelMd.copyWith(
          color: disabled
              ? AppColors.textMuted
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        source.summaryLabel,
        style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (locked)
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.xs),
              child: StatusChip(
                label: 'Locked',
                variant: StatusChipVariant.warning,
              ),
            ),
          if (multiSelect)
            Checkbox(value: checked, onChanged: disabled ? null : (_) => onTap?.call()),
        ],
      ),
    );
  }
}
