import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../drawer/application/drawer_providers.dart';
import '../../drawer/domain/drawer_user.dart';
import '../data/mock_backup_repository.dart';
import '../data/mock_backup_snapshots.dart';
import '../domain/backup_repository.dart';
import '../domain/backup_settings.dart';
import '../domain/backup_snapshot.dart';
import '../domain/backup_status.dart';
import 'backup_settings_provider.dart';
import 'restore_controller.dart';

/// Dependency provider for the swappable [BackupRepository].
final Provider<BackupRepository> backupRepositoryProvider =
    Provider<BackupRepository>((_) => const MockBackupRepository());

/// Optional step-duration override used in widget and unit tests.
final Provider<Duration?> backupStepDurationProvider = Provider<Duration?>(
  (_) => null,
);

/// Mock connectivity notifier indicating whether the device is on mobile data.
class MobileDataNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setMobileData(bool value) => state = value;
}

/// Always-on-mobile-data test/gallery override.
class AlwaysMobileDataNotifier extends MobileDataNotifier {
  @override
  bool build() => true;
}

/// Provider exposing simulated mobile-data connectivity (`false` = Wi-Fi).
final NotifierProvider<MobileDataNotifier, bool> isMobileDataProvider =
    NotifierProvider<MobileDataNotifier, bool>(MobileDataNotifier.new);

/// Manages the simulated Google Drive Backup & Sync state machine.
class BackupController extends Notifier<BackupState> {
  static const int _totalFiles = 30;
  static const int _docCount = 42;
  static const String _sizeLabel = '420 MB';

  Timer? _timer;
  BackupErrorKind? _forcedError;
  bool _hasBackedUp = false;
  BackupState _stateBeforeRun = const BackupNeverBackedUp();

  @override
  BackupState build() {
    ref.onDispose(_cancelTimer);
    final DrawerUser? user = ref.watch(drawerUserProvider);
    if (user == null) {
      _cancelTimer();
      return const BackupSignedOut();
    }
    return const BackupNeverBackedUp();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Configures a simulated error for gallery preview or tests.
  void setForcedError(BackupErrorKind? kind) {
    _forcedError = kind;
  }

  /// Sets state directly for static gallery screenshots without spawning timers.
  void freezeState(BackupState frozen) {
    _cancelTimer();
    _hasBackedUp =
        frozen is BackupComplete ||
        (frozen is BackupError && frozen.hasCompletedBackup);
    state = frozen;
  }

  /// Available snapshots based on whether a backup has completed.
  List<BackupSnapshot> availableSnapshots() {
    if (!_hasBackedUp && state is! BackupComplete) {
      return const <BackupSnapshot>[];
    }
    return mockBackupSnapshots;
  }

  /// Starts a simulated Google Drive backup upload.
  void startBackup({bool allowMobileData = false}) {
    _cancelTimer();
    final DrawerUser? user = ref.read(drawerUserProvider);
    if (user == null) {
      state = const BackupSignedOut();
      return;
    }

    if (state is BackupNeverBackedUp || state is BackupComplete) {
      _stateBeforeRun = state;
    }

    final BackupErrorKind? forced = _forcedError;
    if (forced != null) {
      state = BackupError(
        forced,
        hasCompletedBackup: _hasBackedUp,
        lastBackupLabel: _hasBackedUp ? 'Today, 10:42 AM' : 'Never',
      );
      return;
    }

    final BackupSettings settings = ref.read(backupSettingsProvider);
    final bool onMobileData = ref.read(isMobileDataProvider);
    if (settings.wifiOnly && onMobileData && !allowMobileData) {
      state = BackupError(
        BackupErrorKind.waitingForWifi,
        hasCompletedBackup: _hasBackedUp,
        lastBackupLabel: _hasBackedUp ? 'Today, 10:42 AM' : 'Never',
      );
      return;
    }

    _runTicker(startDone: 1, overWifi: !onMobileData);
  }

  void _runTicker({required int startDone, required bool overWifi}) {
    _cancelTimer();
    int done = startDone;
    state = BackupRunning(
      progress: done / _totalFiles,
      done: done,
      total: _totalFiles,
      overWifi: overWifi,
    );

    final Duration tickDuration =
        ref.read(backupStepDurationProvider) ??
        const Duration(milliseconds: 80);

    _timer = Timer.periodic(tickDuration, (Timer timer) {
      if (done >= _totalFiles) {
        timer.cancel();
        _timer = null;
        _hasBackedUp = true;
        ref.read(backupRepositoryProvider).startBackup();
        state = const BackupComplete(
          lastBackupLabel: 'Today, 10:42 AM',
          docCount: _docCount,
          sizeLabel: _sizeLabel,
        );
        return;
      }
      done += 1;
      state = BackupRunning(
        progress: done / _totalFiles,
        done: done,
        total: _totalFiles,
        overWifi: overWifi,
      );
    });
  }

  /// Pauses an active backup upload.
  void pause() {
    final BackupState current = state;
    if (current is! BackupRunning) return;
    _cancelTimer();
    state = BackupPaused(
      done: current.done,
      total: current.total,
      overWifi: current.overWifi,
    );
  }

  /// Resumes a paused backup upload.
  void resume() {
    final BackupState current = state;
    if (current is! BackupPaused) return;
    _runTicker(startDone: current.done, overWifi: current.overWifi);
  }

  /// Cancels an active or paused backup upload and returns to the prior state.
  void cancel() {
    _cancelTimer();
    state = _stateBeforeRun;
  }

  /// Retries after an error or performs the error's recovery action.
  void retryAfterError() {
    final BackupState current = state;
    if (current is BackupError &&
        current.kind == BackupErrorKind.waitingForWifi) {
      startBackup(allowMobileData: true);
      return;
    }
    _forcedError = null;
    startBackup();
  }

  /// Starts restoring the snapshot identified by [snapshotId].
  void restore(String snapshotId) {
    final List<BackupSnapshot> snapshots = availableSnapshots();
    final List<BackupSnapshot> source = snapshots.isNotEmpty
        ? snapshots
        : mockBackupSnapshots;
    final BackupSnapshot target = source.firstWhere(
      (BackupSnapshot item) => item.id == snapshotId,
      orElse: () => source.first,
    );
    ref.read(restoreControllerProvider.notifier).startRestore(target);
  }
}

/// Provider exposing the active [BackupState].
final NotifierProvider<BackupController, BackupState> backupControllerProvider =
    NotifierProvider<BackupController, BackupState>(BackupController.new);
