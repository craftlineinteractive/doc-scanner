import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/vault_providers.dart';
import '../../core/storage/app_directories.dart';
import '../../core/storage/free_space_source.dart';
import '../../core/storage/vault.dart';
import '../../core/storage/vault_layout.dart';
import '../../core/storage/vault_maintenance.dart';
import '../../core/storage/vault_selftest.dart';
import '../../core/storage/vault_stats.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/doc_colors.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../core/widgets/buttons/secondary_button.dart';
import '../../core/widgets/chips/status_chip.dart';
import '../../core/widgets/navigation/back_title_bar.dart';

/// Debug/profile diagnostics screen for Private File Vault & Storage stats.
/// Displays counts, byte totals, and pass/fail flags only — never file paths.
class StorageDevScreen extends ConsumerStatefulWidget {
  const StorageDevScreen({super.key});

  @override
  ConsumerState<StorageDevScreen> createState() => _StorageDevScreenState();
}

class _StorageDevScreenState extends ConsumerState<StorageDevScreen> {
  VaultStatsReport? _stats;
  SweepReport? _orphanReport;
  VaultSelfTestReport? _selfTestReport;
  TempCleanupReport? _tempCleanupReport;
  int? _freeBytes;
  bool _loading = true;
  bool _busy = false;
  String? _slowWriteStatus;
  String? _errorType;

  @override
  void initState() {
    super.initState();
    _refreshMetrics();
  }

  Future<void> _refreshMetrics() async {
    setState(() {
      _loading = true;
      _errorType = null;
    });
    try {
      final AppDirectories dirs = await ref.read(appDirectoriesProvider.future);
      final FreeSpaceSource freeSource = ref.read(freeSpaceSourceProvider);
      final VaultStatsReport stats = await VaultStats.measure(dirs);
      final int? free = await freeSource.freeBytes();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _freeBytes = free;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorType = error.runtimeType.toString();
      });
    }
  }

  Future<void> _runSelfTest() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final Vault vault = await ref.read(vaultProvider.future);
      final VaultMaintenance maint = await ref.read(vaultMaintenanceProvider.future);
      final FreeSpaceSource freeSource = ref.read(freeSpaceSourceProvider);
      final VaultSelfTestReport report = await runVaultSelfTest(
        vault: vault,
        maintenance: maint,
        freeSpaceSource: freeSource,
      );
      if (!mounted) return;
      setState(() {
        _selfTestReport = report;
        _orphanReport = report.orphanDryRun ?? _orphanReport;
        _busy = false;
      });
      await _refreshMetrics();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorType = error.runtimeType.toString();
      });
    }
  }

  Future<void> _runOrphanDryRun() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final VaultMaintenance maint = await ref.read(vaultMaintenanceProvider.future);
      final SweepReport report = await maint.sweepOrphans(mode: SweepMode.dryRun);
      if (!mounted) return;
      setState(() {
        _orphanReport = report;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorType = error.runtimeType.toString();
      });
    }
  }

  Future<void> _clearCache() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final VaultMaintenance maint = await ref.read(vaultMaintenanceProvider.future);
      await maint.clearCache();
      if (!mounted) return;
      setState(() => _busy = false);
      await _refreshMetrics();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorType = error.runtimeType.toString();
      });
    }
  }

  Future<void> _startSlowWrite() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _slowWriteStatus = 'Streaming 0 / 64 MiB';
    });
    try {
      final Vault vault = await ref.read(vaultProvider.future);
      const int totalChunks = 64;
      const int chunkBytes = 1024 * 1024;
      final String targetRel = VaultLayout.pageOriginal(
        kVaultSelfTestDocId,
        'ffffffffffffffffffffffffffffffff',
        'jpg',
      );
      Stream<List<int>> slowChunks() async* {
        final Uint8List buf = Uint8List(chunkBytes);
        for (int i = 1; i <= totalChunks; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          if (!mounted) return;
          setState(() => _slowWriteStatus = 'Streaming $i / $totalChunks MiB');
          yield buf;
        }
      }

      await vault.writeStream(
        targetRel,
        slowChunks(),
        expectedBytes: totalChunks * chunkBytes,
      );
      if (!mounted) return;
      setState(() {
        _slowWriteStatus = 'Completed 64 MiB';
        _busy = false;
      });
      await _refreshMetrics();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _slowWriteStatus = 'Stopped (${error.runtimeType})';
        _busy = false;
      });
    }
  }

  Future<void> _cleanTempIgnoreAge() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final VaultMaintenance maint = await ref.read(vaultMaintenanceProvider.future);
      final TempCleanupReport rep = await maint.cleanStaleTemp(maxAgeMs: 0);
      if (!mounted) return;
      setState(() {
        _tempCleanupReport = rep;
        _busy = false;
      });
      await _refreshMetrics();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorType = error.runtimeType.toString();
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
    final VaultStatsReport? stats = _stats;
    final String freeLabel = _freeBytes == null
        ? 'unknown'
        : 'known (${(_freeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB)';

    return Scaffold(
      appBar: BackTitleBar(
        title: 'Vault & Storage Diagnostics',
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
            else if (_errorType != null)
              _DevCard(
                docColors: docColors,
                title: 'ERROR',
                rows: <MapEntry<String, String>>[
                  MapEntry<String, String>('Type', _errorType!),
                ],
              )
            else ...<Widget>[
              _DevCard(
                docColors: docColors,
                title: 'VAULT SUMMARY',
                rows: <MapEntry<String, String>>[
                  const MapEntry<String, String>('Layout version', '1'),
                  MapEntry<String, String>('Free space', freeLabel),
                  MapEntry<String, String>(
                    'Cache bytes',
                    '${stats?.cacheBytes ?? 0} B (${stats?.cacheFileCount ?? 0} files)',
                  ),
                  MapEntry<String, String>(
                    'Total vault bytes',
                    '${stats?.totalVaultBytes ?? 0} B (${stats?.totalVaultFiles ?? 0} files)',
                  ),
                  if (_slowWriteStatus != null)
                    MapEntry<String, String>('Slow write', _slowWriteStatus!),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (stats != null)
                _DevCard(
                  docColors: docColors,
                  title: 'VAULT AREAS',
                  rows: stats.areas.entries
                      .map(
                        (MapEntry<String, VaultAreaStats> e) =>
                            MapEntry<String, String>(
                              e.key,
                              '${e.value.bytes} B (${e.value.fileCount} files)',
                            ),
                      )
                      .toList(),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: 'Run self-test',
              onPressed: _busy ? null : _runSelfTest,
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Orphan scan (dry run)',
              onPressed: _busy ? null : _runOrphanDryRun,
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Clear cache',
              onPressed: _busy ? null : _clearCache,
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Start 64 MB slow write',
              onPressed: _busy ? null : _startSlowWrite,
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Clean temp (ignore age)',
              onPressed: _busy ? null : _cleanTempIgnoreAge,
            ),
            if (_orphanReport != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _DevCard(
                docColors: docColors,
                title: 'ORPHAN DRY RUN',
                rows: <MapEntry<String, String>>[
                  MapEntry<String, String>('Status', _orphanReport!.status.name),
                  MapEntry<String, String>('Orphans', '${_orphanReport!.orphanCount}'),
                  MapEntry<String, String>('Orphan bytes', '${_orphanReport!.orphanBytes} B'),
                  MapEntry<String, String>('Dangling refs', '${_orphanReport!.danglingCount}'),
                ],
              ),
            ],
            if (_tempCleanupReport != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _DevCard(
                docColors: docColors,
                title: 'TEMP CLEANUP',
                rows: <MapEntry<String, String>>[
                  MapEntry<String, String>('Deleted', '${_tempCleanupReport!.deleted}'),
                  MapEntry<String, String>('Failed', '${_tempCleanupReport!.failed}'),
                ],
              ),
            ],
            if (_selfTestReport != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _DevCard(
                docColors: docColors,
                title: 'SELF-TEST RESULT',
                rows: _selfTestReport!.steps
                    .map(
                      (VaultSelfTestStep s) => MapEntry<String, String>(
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

class _DevCard extends StatelessWidget {
  const _DevCard({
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
