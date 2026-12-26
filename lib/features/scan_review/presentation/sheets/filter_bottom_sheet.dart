import 'package:flutter/material.dart';
import '../../../../core/widgets/chips/filter_preset_thumb.dart';
import '../../../../core/widgets/mock/mock_document_page.dart';
import '../../domain/scan_filter.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

/// Modal bottom sheet for choosing scan filter presets with live updates and thumbnail strip.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({
    super.key,
    required this.initialFilter,
    required this.onFilterChanged,
  });

  final ScanFilter initialFilter;
  final ValueChanged<ScanFilter> onFilterChanged;

  static Future<ScanFilter?> show(
    BuildContext context, {
    required ScanFilter currentFilter,
    required ValueChanged<ScanFilter> onFilterChanged,
  }) {
    return showModalBottomSheet<ScanFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => FilterBottomSheet(
        initialFilter: currentFilter,
        onFilterChanged: onFilterChanged,
      ),
    );
  }

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late ScanFilter _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Filters',
      subtitle: '${ScanFilter.values.length} Presets',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Horizontal strip of 5 filter presets
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ScanFilter.values.map((filter) {
                  final bool isSelected = filter == _selected;
                  Widget? previewWidget;

                  final filterMatrix = filter.colorFilter;
                  if (filterMatrix != null) {
                    previewWidget = ColorFiltered(
                      colorFilter: filterMatrix,
                      child: const MockDocumentPage(
                        variant: MockDocumentVariant.receipt,
                        showBorder: false,
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterPresetThumb(
                      name: filter.label,
                      isSelected: isSelected,
                      preview: previewWidget,
                      onTap: () {
                        setState(() => _selected = filter);
                        widget.onFilterChanged(filter);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            PrimaryButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(_selected),
            ),
          ],
        ),
      ),
    );
  }
}
