import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/backup_settings_provider.dart';
import '../../domain/backup_settings.dart';

/// Bottom sheet allowing the user to select automatic backup frequency.
class AutoBackupFrequencySheet extends ConsumerStatefulWidget {
  const AutoBackupFrequencySheet({super.key});

  /// Opens [AutoBackupFrequencySheet] inside [AppBottomSheet].
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppBottomSheet(
        title: 'Auto backup frequency',
        onClose: () => Navigator.of(context).pop(),
        child: const AutoBackupFrequencySheet(),
      ),
    );
  }

  @override
  ConsumerState<AutoBackupFrequencySheet> createState() =>
      _AutoBackupFrequencySheetState();
}

class _AutoBackupFrequencySheetState
    extends ConsumerState<AutoBackupFrequencySheet> {
  AutoBackupFrequency? _draft;

  @override
  Widget build(BuildContext context) {
    final AutoBackupFrequency current =
        _draft ?? ref.watch(backupSettingsProvider).frequency;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final AutoBackupFrequency freq in AutoBackupFrequency.values)
            RadioTile<AutoBackupFrequency>(
              value: freq,
              groupValue: current,
              title: freq.label,
              onChanged: (AutoBackupFrequency? value) {
                if (value != null) {
                  setState(() => _draft = value);
                }
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: PrimaryButton(
                  label: 'OK',
                  onPressed: () {
                    ref
                        .read(backupSettingsProvider.notifier)
                        .setFrequency(current);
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
