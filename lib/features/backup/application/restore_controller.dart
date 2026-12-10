import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/backup_snapshot.dart';
import 'backup_controller.dart';

/// Sealed-style state for the simulated Drive restore flow.
sealed class RestoreJobState {
  const RestoreJobState();
}

final class RestoreIdle extends RestoreJobState {
  const RestoreIdle();
}

final class RestoreRunning extends RestoreJobState {
  const RestoreRunning({
    required this.snapshotId,
    required this.done,
    required this.total,
  });

  final String snapshotId;
  final int done;
  final int total;

  double get progress => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);
}

final class RestoreSuccess extends RestoreJobState {
  const RestoreSuccess({required this.documentCount});

  final int documentCount;
}

final class RestoreCancelled extends RestoreJobState {
  const RestoreCancelled();
}

/// Drives simulated snapshot restoration progress with cancel-safe timers.
class RestoreController extends Notifier<RestoreJobState> {
  Timer? _timer;

  @override
  RestoreJobState build() {
    ref.onDispose(_cancelTimer);
    return const RestoreIdle();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Freezes state for static gallery screenshots without spawning timers.
  void freezeState(RestoreJobState frozen) {
    _cancelTimer();
    state = frozen;
  }

  /// Resets restore state back to idle.
  void reset() {
    _cancelTimer();
    state = const RestoreIdle();
  }

  /// Starts simulated restoration of [snapshot] documents.
  void startRestore(BackupSnapshot snapshot) {
    _cancelTimer();
    final int total = snapshot.documentCount < 1 ? 1 : snapshot.documentCount;
    final Duration tickDuration =
        ref.read(backupStepDurationProvider) ??
        const Duration(milliseconds: 55);

    int done = 1;
    state = RestoreRunning(snapshotId: snapshot.id, done: done, total: total);

    _timer = Timer.periodic(tickDuration, (Timer timer) {
      if (done >= total) {
        timer.cancel();
        _timer = null;
        ref.read(backupRepositoryProvider).restore(snapshot.id);
        state = RestoreSuccess(documentCount: total);
        return;
      }
      done += 1;
      state = RestoreRunning(snapshotId: snapshot.id, done: done, total: total);
    });
  }

  /// Cancels an active restore operation cleanly.
  void cancel() {
    _cancelTimer();
    state = const RestoreCancelled();
  }
}

/// Provider exposing the active [RestoreJobState].
final NotifierProvider<RestoreController, RestoreJobState>
restoreControllerProvider =
    NotifierProvider<RestoreController, RestoreJobState>(RestoreController.new);
