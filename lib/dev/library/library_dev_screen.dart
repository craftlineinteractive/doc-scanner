import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/vault_providers.dart';
import '../../app/routes.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/storage/app_directories.dart';
import '../../core/storage/free_space_source.dart';
import '../../core/storage/vault.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/doc_colors.dart';
import '../../core/widgets/buttons/primary_button.dart';
import '../../core/widgets/buttons/secondary_button.dart';
import '../../core/widgets/chips/status_chip.dart';
import '../../core/widgets/navigation/back_title_bar.dart';
import '../../features/home/application/home_providers.dart';
import '../../features/trash/application/trash_providers.dart';
import '../demo_data_scope.dart';
import 'library_dev_trash_ops.dart';
import 'library_selftest.dart';

/// Debug/profile diagnostics & benchmark screen for the persistent library.
class LibraryDevScreen extends ConsumerStatefulWidget {
  const LibraryDevScreen({super.key});

  @override
  ConsumerState<LibraryDevScreen> createState() => _LibraryDevScreenState();
}

class _LibraryDevScreenState extends ConsumerState<LibraryDevScreen> {
  LibraryDevSnapshot? _snapshot;
  LibraryInvariantReport? _invariants;
  LibrarySelfTestReport? _selfTest;
  String? _statusNote;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final AppDirectories dirs = await ref.read(appDirectoriesProvider.future);
      final LibraryDevSnapshot snap = await inspectLibraryState(db, dirs);
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _statusNote = 'Refresh error: ${error.runtimeType}';
      });
    }
  }

  Future<void> _runOp(Future<String> Function(AppDatabase db, Vault vault) fn) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusNote = null;
    });
    try {
      final AppDatabase db = ref.read(appDatabaseProvider);
      final Vault vault = await ref.read(vaultProvider.future);
      final String note = await fn(db, vault);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusNote = note;
      });
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusNote = 'Op failed: ${error.runtimeType}';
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
    final bool isDemo = ref.watch(demoDataProvider);
    final Duration delay = ref.watch(libraryOpsPerFileDelayProvider);
    final bool slowMergeOn = delay > Duration.zero;
    final Duration deleteDelay = ref.watch(trashOpsPerFileDelayProvider);
    final bool slowDeleteOn = deleteDelay > Duration.zero;

    return Scaffold(
      appBar: const BackTitleBar(title: 'Library Diagnostics'),
      body: ListView(
        padding: AppSpacing.screenListPadding,
        children: <Widget>[
          if (isDemo)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Material(
                color: docColors.goldTint,
                borderRadius: AppRadii.roundedCard,
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Demo mode is currently active. Switch to Empty/Production mode to inspect SQLite live.',
                        style: AppTypography.bodySm,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SecondaryButton(
                        label: 'Open Production Home',
                        onPressed: () {
                          DemoDataController.instance.openEmptyApp(
                            fallbackRouter: GoRouter.maybeOf(context),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_snapshot != null) _SnapshotCard(snapshot: _snapshot!),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            ),
          const SizedBox(height: AppSpacing.md),
          Material(
            color: Theme.of(context).cardTheme.color,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.roundedCard,
              side: BorderSide(color: docColors.hairline),
            ),
            child: SwitchListTile(
              title: const Text('Slow Merge Delay (1.2s / page)'),
              subtitle: const Text(
                'Pause per page during duplicate & merge for force-stop kill tests',
              ),
              value: slowMergeOn,
              onChanged: (bool val) {
                ref
                    .read(libraryOpsPerFileDelayProvider.notifier)
                    .setDelay(
                      val ? const Duration(milliseconds: 1200) : Duration.zero,
                    );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: Theme.of(context).cardTheme.color,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.roundedCard,
              side: BorderSide(color: docColors.hairline),
            ),
            child: SwitchListTile(
              title: const Text('Slow Delete Delay (1.2s / file)'),
              subtitle: const Text(
                'Pause per file during permanent Trash deletion for kill tests',
              ),
              value: slowDeleteOn,
              onChanged: (bool val) {
                ref
                    .read(trashOpsPerFileDelayProvider.notifier)
                    .setDelay(
                      val ? const Duration(milliseconds: 1200) : Duration.zero,
                    );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Seed 50 Docs ($kDevSeedIdPrefix prefix)',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await seedDevLibrary(db, vault, docCount: 50);
                    return 'Seeded ${res.docsAffected} docs in ${res.elapsedMs} ms';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Seed 3,000 Docs (Perf Bench)',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await seedDevLibrary(db, vault, docCount: 3000);
                    return 'Seeded ${res.docsAffected} docs in ${res.elapsedMs} ms';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Wipe Seeded Data ($kDevSeedIdPrefix only)',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await wipeDevSeededLibrary(db, vault);
                    return 'Wiped ${res.docsAffected} docs, ${res.foldersAffected} folders, ${res.pagesAffected} files in ${res.elapsedMs} ms';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Run 13 Invariants Check',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final rep = await runLibraryInvariants(db, vault);
                    setState(() => _invariants = rep);
                    final int totalOrphans =
                        rep.withinGraceOrphanCount + rep.staleOrphanCount;
                    if (!rep.passed) {
                      return 'Invariants FAIL (${rep.violations.length})'
                          '${totalOrphans > 0 ? ', Warnings ($totalOrphans orphans)' : ''}';
                    }
                    return totalOrphans > 0
                        ? 'Invariants PASS (${rep.checkedDocs} docs, ${rep.checkedPages} pages), '
                            'Warnings ($totalOrphans orphans: ${rep.withinGraceOrphanCount} recent, ${rep.staleOrphanCount} stale)'
                        : 'Invariants PASS (${rep.checkedDocs} docs, ${rep.checkedPages} pages)';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Seed 20 Tagged Docs',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await seedTaggedDevDocuments(db, vault);
                    return 'Seeded ${res.docsCreated} tagged docs, ${res.tagsCreated} tags in ${res.elapsedMs} ms';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Trash All Seeded Docs',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final n = await trashAllSeededDocuments(db);
                    return 'Moved $n seeded docs to Trash';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Age Trash by 29 Days',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final n = await ageAllTrashDays(db, days: 29);
                    return 'Aged $n trashed items by 29 days';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Age Trash by 31 Days',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final n = await ageAllTrashDays(db, days: 31);
                    return 'Aged $n trashed items by 31 days';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Run Purge Now',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await runPurgeNowDev(db, vault);
                    return res.skippedDueToClock
                        ? 'Purge skipped: device clock behind'
                        : 'Purged ${res.deletedDocuments} docs, ${res.deletedFolders} folders, ${res.deletedFiles} files (rem=${res.remainingExpired})';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Purge Dry Run',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await purgeDryRunDev(db);
                    return 'Dry run: ${res.eligibleCount} expired (clockBehind=${res.clockBehind})';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Slow Permanent Delete (3 Seeded Docs)',
            onPressed: _busy
                ? null
                : () => _runOp((db, vault) async {
                    final res = await slowPermanentDeleteSeededDocs(db, vault);
                    return 'Slow deleted ${res.deletedDocuments} docs, ${res.deletedFiles} files';
                  }),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Run Isolated Self-Test (Temp Cache)',
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    final AppDirectories dirs = await ref.read(
                      appDirectoriesProvider.future,
                    );
                    final FreeSpaceSource freeSource = ref.read(
                      freeSpaceSourceProvider,
                    );
                    final rep = await runLibrarySelfTest(
                      cacheRoot: dirs.cacheDir,
                      freeSpace: freeSource,
                    );
                    if (!mounted) return;
                    setState(() {
                      _busy = false;
                      _selfTest = rep;
                      _statusNote = rep.passed
                          ? 'Self-test PASS (${rep.stepCount} steps)'
                          : 'Self-test FAIL step=${rep.failedStep}';
                    });
                  },
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Open Home',
            onPressed: () => context.go(AppRoutes.home),
          ),
          if (_statusNote != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              _statusNote!,
              style: AppTypography.labelMd.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_invariants != null && _invariants!.violations.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            for (final String v in _invariants!.violations.take(10))
              Text(
                v,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.destructive,
                ),
              ),
          ],
          if (_invariants != null && _invariants!.warnings.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            for (final String w in _invariants!.warnings.take(10))
              Text(
                'WARNING: $w',
                style: AppTypography.bodySm.copyWith(
                  color: docColors.gold,
                ),
              ),
          ],
          if (_selfTest != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            StatusChip(
              label: _selfTest!.passed
                  ? 'SELFTEST PASS (${_selfTest!.stepCount} steps)'
                  : 'SELFTEST FAIL (${_selfTest!.failedStep})',
              variant: _selfTest!.passed
                  ? StatusChipVariant.success
                  : StatusChipVariant.destructive,
            ),
          ],
        ],
      ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({required this.snapshot});

  final LibraryDevSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Material(
      color: Theme.of(context).cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.roundedCard,
        side: BorderSide(color: docColors.hairline),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Live SQLite + Vault State', style: AppTypography.headlineSm),
            const SizedBox(height: AppSpacing.sm),
            _row('Active Folders', '${snapshot.activeFolders}'),
            _row('Active Docs', '${snapshot.activeDocs}'),
            _row('Trashed Folders', '${snapshot.trashedFolders}'),
            _row('Trashed Docs', '${snapshot.trashedDocs}'),
            _row('Seeded Docs ($kDevSeedIdPrefix)', '${snapshot.seededDocs}'),
            _row('DB Pages', '${snapshot.totalPages}'),
            _row('Vault Files (docs+thumbs)', '${snapshot.storedPageFiles}'),
            _row(
              'Active / Trash MB',
              '${(snapshot.activeBytes / (1024 * 1024)).toStringAsFixed(2)} / ${(snapshot.trashedBytes / (1024 * 1024)).toStringAsFixed(2)} MB',
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(k, style: AppTypography.bodySm),
          Text(
            v,
            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
