import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/sort_providers.dart';
import '../../domain/sort_option.dart';

/// Bottom sheet allowing the user to pick one of 6 [SortOption] values.
class SortSheet extends ConsumerStatefulWidget {
  const SortSheet({
    super.key,
    required this.initialOption,
    required this.onApply,
  });

  final SortOption initialOption;
  final ValueChanged<SortOption> onApply;

  static Future<void> showForHome(BuildContext context, WidgetRef ref) {
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Sort by',
      child: SortSheet(
        initialOption: ref.read(homeSortProvider),
        onApply: (SortOption next) =>
            ref.read(homeSortProvider.notifier).setSort(next),
      ),
    );
  }

  static Future<void> showForFolder(BuildContext context, WidgetRef ref) {
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Sort by',
      child: SortSheet(
        initialOption: ref.read(folderSortProvider),
        onApply: (SortOption next) =>
            ref.read(folderSortProvider.notifier).setSort(next),
      ),
    );
  }

  @override
  ConsumerState<SortSheet> createState() => _SortSheetState();
}

class _SortSheetState extends ConsumerState<SortSheet> {
  late SortOption _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialOption;
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: SortOption.values.map((SortOption option) {
                  return RadioTile<SortOption>(
                    value: option,
                    groupValue: _selected,
                    title: option.label,
                    onChanged: (SortOption? val) {
                      if (val != null) setState(() => _selected = val);
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: AppStrings.cancel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Apply',
                  onPressed: () {
                    widget.onApply(_selected);
                    Navigator.of(context).pop();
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
