import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/clock_provider.dart';
import '../domain/purge_policy.dart';
import '../domain/trash_repository.dart';
import 'trash_providers.dart';

/// Coordinates capped, chunked, de-duplicated 30-day Trash auto-purge across
/// startup, foreground resume (6h cooldown), and Trash screen opens (60s dedup).
class TrashPurgeScheduler {
  TrashPurgeScheduler({
    required PersistentTrashRepository repository,
    AppClock? clock,
    this.resumeCooldown = TrashPurgePolicy.resumeCooldown,
    this.dedupWindow = TrashPurgePolicy.triggerDedupWindow,
    this.maxDocumentsPerRun = TrashPurgePolicy.maxDocumentsPerRun,
    this.batchSize = TrashPurgePolicy.batchSize,
    AppLogger? logger,
  }) : _repo = repository,
       _clock = clock ?? DateTime.now,
       _logger = logger ?? AppLogger.instance;

  final PersistentTrashRepository _repo;
  final AppClock _clock;
  final Duration resumeCooldown;
  final Duration dedupWindow;
  final int maxDocumentsPerRun;
  final int batchSize;
  final AppLogger _logger;

  bool _isRunning = false;
  int? _lastStartedAtMs;
  int? _lastResumeAttemptAtMs;
  int _runCount = 0;

  int get completedOrStartedRuns => _runCount;
  bool get isRunning => _isRunning;

  Future<TrashPurgeResult> runOnStartup() => _runInternal();

  Future<TrashPurgeResult> runOnTrashOpened() => _runInternal();

  Future<TrashPurgeResult> runOnResume() {
    final int nowMs = _clock().millisecondsSinceEpoch;
    if (TrashPurgePolicy.shouldSkipResume(
      nowMs: nowMs,
      lastResumeMs: _lastResumeAttemptAtMs,
      cooldown: resumeCooldown,
    )) {
      return Future<TrashPurgeResult>.value(const TrashPurgeResult());
    }
    _lastResumeAttemptAtMs = nowMs;
    return _runInternal();
  }

  /// Runs a purge immediately (bypassing the 60s dedup window when triggered
  /// manually by dev tools unless another purge is currently running).
  Future<TrashPurgeResult> runNow({bool bypassDedup = false}) =>
      _runInternal(bypassDedup: bypassDedup);

  Future<TrashPurgeResult> _runInternal({bool bypassDedup = false}) async {
    final int nowMs = _clock().millisecondsSinceEpoch;
    if (TrashPurgePolicy.shouldSkipTrigger(
      isRunning: _isRunning,
      nowMs: nowMs,
      lastStartedMs: bypassDedup ? null : _lastStartedAtMs,
      dedupWindow: dedupWindow,
    )) {
      return const TrashPurgeResult();
    }

    _isRunning = true;
    _lastStartedAtMs = nowMs;
    _runCount++;

    int totalFolders = 0;
    int totalDocs = 0;
    int totalFiles = 0;
    int totalVaultFailures = 0;
    int remaining = 0;

    try {
      final int maxKnown = await _repo.maxKnownTimestampMs();
      if (TrashPurgePolicy.isClockBehind(
        nowMs: nowMs,
        maxKnownTimestampMs: maxKnown,
      )) {
        _logger.w('Trash purge skipped: device clock behind library timestamps');
        return const TrashPurgeResult(skippedDueToClock: true);
      }

      final int expiredCount = await _repo.countExpired(nowMs);
      if (expiredCount == 0) {
        return const TrashPurgeResult();
      }

      while (totalDocs < maxDocumentsPerRun) {
        final int nextCap = min(batchSize, maxDocumentsPerRun - totalDocs);
        final TrashPurgeResult batch = await _repo.purgeExpiredBatch(
          nowMs: nowMs,
          batchSize: nextCap,
        );
        totalFolders += batch.deletedFolders;
        totalDocs += batch.deletedDocuments;
        totalFiles += batch.deletedFiles;
        totalVaultFailures += batch.vaultFailures;
        remaining = batch.remainingExpired;

        if ((batch.deletedDocuments == 0 && batch.deletedFolders == 0) ||
            remaining == 0 ||
            totalDocs >= maxDocumentsPerRun) {
          break;
        }
        await Future<void>.delayed(Duration.zero);
      }

      if (totalDocs > 0 || totalFolders > 0) {
        _logger.i('Expired trash items purged', <String, Object?>{
          'folders': totalFolders,
          'docs': totalDocs,
          'filesDeleted': totalFiles,
          'vaultFailures': totalVaultFailures,
          'remaining': remaining,
        });
      }
      return TrashPurgeResult(
        deletedFolders: totalFolders,
        deletedDocuments: totalDocs,
        deletedFiles: totalFiles,
        vaultFailures: totalVaultFailures,
        remainingExpired: remaining,
      );
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      _logger.w('Trash purge failed cleanly', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      return TrashPurgeResult(
        deletedFolders: totalFolders,
        deletedDocuments: totalDocs,
        deletedFiles: totalFiles,
        vaultFailures: totalVaultFailures,
        remainingExpired: remaining,
      );
    } finally {
      _isRunning = false;
    }
  }
}

/// Active 30-day Trash purge scheduler (`null` in demo/unit-test environments
/// unless [persistentTrashRepositoryProvider] is active).
final Provider<TrashPurgeScheduler?> trashPurgeSchedulerProvider =
    Provider<TrashPurgeScheduler?>((Ref ref) {
      final PersistentTrashRepository? repo = ref.watch(
        persistentTrashRepositoryProvider,
      );
      if (repo == null) return null;
      return TrashPurgeScheduler(
        repository: repo,
        clock: ref.watch(clockProvider),
      );
    });
