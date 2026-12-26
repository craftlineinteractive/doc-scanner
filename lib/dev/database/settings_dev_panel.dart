import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_provider.dart';
import '../../core/database/settings_selftest.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/doc_colors.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../features/settings/application/settings_coordinator.dart';
import '../../features/settings/domain/settings_keys.dart';
import 'dev_info_card.dart';

/// `/dev/database` section listing which settings are stored (key names only,
/// never values) and running the rolled-back settings self-test.
class SettingsDevPanel extends ConsumerStatefulWidget {
  const SettingsDevPanel({super.key});

  @override
  ConsumerState<SettingsDevPanel> createState() => _SettingsDevPanelState();
}

class _SettingsDevPanelState extends ConsumerState<SettingsDevPanel> {
  List<String> _storedKeys = const <String>[];
  SettingsSelfTestReport? _report;
  String? _errorType;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    try {
      final List<String> keys = await ref
          .read(appDatabaseProvider)
          .settingsDao
          .listKeys();
      if (mounted) setState(() => _storedKeys = keys);
    } catch (error) {
      if (mounted) setState(() => _errorType = error.runtimeType.toString());
    }
  }

  Future<void> _runSelfTest() async {
    setState(() => _running = true);
    final SettingsSelfTestReport report = await runSettingsSelfTest(
      ref.read(appDatabaseProvider),
    );
    if (!mounted) return;
    setState(() {
      _report = report;
      _running = false;
    });
    await _loadKeys();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final SettingsCoordinator coordinator = ref.watch(
      settingsCoordinatorProvider,
    );
    final SettingsSelfTestReport? report = _report;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DevInfoCard(
          docColors: docColors,
          title: 'SETTINGS',
          rows: <MapEntry<String, String>>[
            MapEntry<String, String>(
              'Catalogued',
              '${kSettingsCatalogue.length}',
            ),
            MapEntry<String, String>('Stored', '${_storedKeys.length}'),
            MapEntry<String, String>(
              'Unsaved',
              '${coordinator.pendingKeyCount}',
            ),
            if (_errorType != null)
              MapEntry<String, String>('Error', _errorType!),
            for (final String key in _storedKeys)
              MapEntry<String, String>(key, 'saved'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: _running ? 'Running...' : 'Run settings self-test',
          onPressed: _running ? null : _runSelfTest,
        ),
        if (report != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          DevInfoCard(
            docColors: docColors,
            title: 'SETTINGS SELF-TEST RESULT',
            rows: <MapEntry<String, String>>[
              for (final String step in report.passedSteps)
                MapEntry<String, String>(step, 'PASS'),
              if (report.failedStep != null)
                MapEntry<String, String>(report.failedStep!, 'FAIL'),
            ],
          ),
        ],
      ],
    );
  }
}
