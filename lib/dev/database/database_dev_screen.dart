import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_opener.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/database_selftest.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/doc_colors.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../core/widgets/chips/status_chip.dart';
import '../../core/widgets/navigation/back_title_bar.dart';

/// Debug/profile diagnostics screen for SQLite configuration and rolled-back
/// CRUD/trash self-testing. Displays schema & count metrics only.
class DatabaseDevScreen extends ConsumerStatefulWidget {
  const DatabaseDevScreen({super.key});

  @override
  ConsumerState<DatabaseDevScreen> createState() => _DatabaseDevScreenState();
}

class _DatabaseDevScreenState extends ConsumerState<DatabaseDevScreen> {
  DbDiagnosticsSnapshot? _snapshot;
  DbSelfTestReport? _report;
  bool _loading = true;
  bool _runningSelfTest = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      File? dbFile;
      try {
        dbFile = await DatabaseOpener.resolveProductionDatabaseFile();
      } catch (_) {
        dbFile = null;
      }
      final DbDiagnosticsSnapshot snap = await inspectDatabase(
        db,
        dbFile: dbFile,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText = error.runtimeType.toString();
      });
    }
  }

  Future<void> _runSelfTest() async {
    if (_runningSelfTest) return;
    setState(() => _runningSelfTest = true);
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final DbSelfTestReport report = await runDatabaseSelfTest(db);
      if (!mounted) return;
      setState(() {
        _report = report;
        _runningSelfTest = false;
      });
      await _loadDiagnostics();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _runningSelfTest = false;
        _errorText = error.runtimeType.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode && !kProfileMode) {
      return const Scaffold(
        body: Center(child: Text('Not available in release builds.')),
      );
    }

    final DocColors docColors = context.docColors;
    final DbDiagnosticsSnapshot? snap = _snapshot;

    return Scaffold(
      appBar: BackTitleBar(
        title: 'Database Diagnostics',
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: StatusChip(
              label: kDebugMode ? 'DEBUG' : 'PROFILE',
              variant: StatusChipVariant.primary,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenListPadding,
          children: <Widget>[
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorText != null)
              _InfoCard(
                docColors: docColors,
                title: 'Error',
                rows: <MapEntry<String, String>>[
                  MapEntry<String, String>('Type', _errorText!),
                ],
              )
            else if (snap != null) ...<Widget>[
              _InfoCard(
                docColors: docColors,
                title: 'PRAGMA & STORAGE',
                rows: <MapEntry<String, String>>[
                  MapEntry<String, String>('Schema version', '${snap.schemaVersion}'),
                  MapEntry<String, String>('Journal mode', snap.journalMode),
                  MapEntry<String, String>(
                    'Foreign keys',
                    snap.foreignKeysOn ? 'ON' : 'OFF',
                  ),
                  MapEntry<String, String>('File size', '${snap.fileSizeBytes} B'),
                  MapEntry<String, String>('Page size', '${snap.pageSizeBytes} B'),
                  MapEntry<String, String>('integrity_check', snap.integrityCheck),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoCard(
                docColors: docColors,
                title: 'TABLE ROW COUNTS',
                rows: snap.rowCounts.entries
                    .map(
                      (MapEntry<String, int> e) =>
                          MapEntry<String, String>(e.key, '${e.value}'),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: _runningSelfTest ? 'Running self-test...' : 'Run self-test',
              onPressed: _runningSelfTest ? null : _runSelfTest,
            ),
            if (_report != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _InfoCard(
                docColors: docColors,
                title: 'SELF-TEST RESULT',
                rows: _report!.steps
                    .map(
                      (DbSelfTestStep s) => MapEntry<String, String>(
                        s.name,
                        s.passed ? 'PASS' : 'FAIL',
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.docColors,
    required this.title,
    required this.rows,
  });

  final DocColors docColors;
  final String title;
  final List<MapEntry<String, String>> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final MapEntry<String, String> row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(row.key, style: AppTypography.bodyMd),
                  Text(
                    row.value,
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
