import 'dart:async';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';

/// Strict FIFO write queue serializing persistent database + Vault mutations so
/// concurrent user actions and background Trash purge never interleave writes.
///
/// Every task is guarded by [timeout]; a throwing or timed-out task logs once
/// by `op` kind only (no user data) and never stalls subsequent tasks.
class SerialWriteQueue {
  SerialWriteQueue({
    this.timeout = const Duration(seconds: 60),
    AppLogger? logger,
  }) : _logger = logger ?? AppLogger.instance;

  final Duration timeout;
  final AppLogger _logger;
  Future<void> _tail = Future<void>.value();
  int _pendingCount = 0;

  /// Current number of running + queued tasks (useful for diagnostics/tests).
  int get pendingCount => _pendingCount;

  /// Resolves when all currently queued tasks finish.
  Future<void> get idle => _tail;

  /// Enqueues [task] labelled [kind] and resolves with its result.
  Future<T> run<T>(
    String kind,
    Future<T> Function() task, {
    Duration? timeout,
  }) {
    final Duration limit = timeout ?? this.timeout;
    final Completer<void> slotDone = Completer<void>();
    final Completer<T> caller = Completer<T>();
    final Future<void> previous = _tail;
    _tail = slotDone.future;
    _pendingCount++;

    () async {
      await previous;
      bool finishedInTime = false;
      try {
        final Future<T> execution = task();
        // Prevent late errors on runaway tasks from turning into uncaught zone errors.
        execution.then<void>((_) {}, onError: (Object _, StackTrace _) {});
        final T value = await execution.timeout(limit);
        finishedInTime = true;
        if (!caller.isCompleted) caller.complete(value);
      } on TimeoutException catch (e, st) {
        _logger.w('Write queue task timed out', <String, Object?>{'op': kind});
        if (!caller.isCompleted) caller.completeError(e, st);
      } catch (error, stackTrace) {
        if (!finishedInTime) {
          final String reason = error is AppException
              ? error.failure.runtimeType.toString()
              : error.runtimeType.toString();
          _logger.w('Write queue task failed', <String, Object?>{
            'op': kind,
            'reason': reason,
          });
          if (!caller.isCompleted) caller.completeError(error, stackTrace);
        }
      } finally {
        _pendingCount--;
        if (!slotDone.isCompleted) slotDone.complete();
      }
    }();

    return caller.future;
  }
}
