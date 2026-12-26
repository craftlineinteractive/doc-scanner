import 'package:flutter/material.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/camera_settings.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

/// Modal bottom sheet allowing selection of document scan resolution quality.
class ScanQualitySheet extends StatefulWidget {
  const ScanQualitySheet({
    super.key,
    required this.initialQuality,
    required this.onSelected,
  });

  final ScanQuality initialQuality;
  final ValueChanged<ScanQuality> onSelected;

  static Future<ScanQuality?> show(
    BuildContext context, {
    required ScanQuality initialQuality,
    required ValueChanged<ScanQuality> onSelected,
  }) {
    return showModalBottomSheet<ScanQuality>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) => ScanQualitySheet(
        initialQuality: initialQuality,
        onSelected: onSelected,
      ),
    );
  }

  @override
  State<ScanQualitySheet> createState() => _ScanQualitySheetState();
}

class _ScanQualitySheetState extends State<ScanQualitySheet> {
  late ScanQuality _selectedQuality;

  @override
  void initState() {
    super.initState();
    _selectedQuality = widget.initialQuality;
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Scan Quality',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final ScanQuality quality in ScanQuality.values)
              SheetOptionTile(
                label: quality.label,
                subtitle: quality.hint,
                isSelected: quality == _selectedQuality,
                showChevron: false,
                onTap: () => setState(() => _selectedQuality = quality),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Done',
              onPressed: () {
                widget.onSelected(_selectedQuality);
                Navigator.of(context).pop(_selectedQuality);
              },
            ),
          ],
        ),
      ),
    );
  }
}
