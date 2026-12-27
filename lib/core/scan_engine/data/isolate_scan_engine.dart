import 'dart:async';
import 'dart:isolate';

import '../domain/crop/flatten_request.dart';
import '../domain/image_header.dart';
import '../domain/scan_engine.dart';
import '../domain/scan_failure.dart';
import '../domain/scan_request.dart';
import 'scan_worker.dart';

/// Most requests that may wait before background work is refused.
const int kMaxWaitingJobs = 24;

/// [ScanEngine] with one long-lived worker isolate.
///
/// Jobs run one at a time, so at most one full-size bitmap is in memory. The
/// worker starts with the first job and is replaced when it dies or hangs.
class IsolateScanEngine implements ScanEngine {
  IsolateScanEngine({this._entryPoint = scanWorkerMain});

  final void Function(SendPort toMain) _entryPoint;
  final List<_Task> _waiting = <_Task>[];
  _Task? _running;
  _Worker? _worker;
  int _nextId = 0;
  bool _disposed = false;

  /// How many workers were started; more than 1 means one was replaced.
  int workersStarted = 0;

  int get waitingCount => _waiting.length;

  @override
  Future<ImageHeader> inspect(ImageSource source) => submit<ImageHeader>(
    InspectJob(source),
    timeout: const Duration(seconds: 10),
    read: (Object? value) => value! as ImageHeader,
  ).result;

  @override
  ScanTask<EngineImage> load(LoadRequest request) => submit<EngineImage>(
    LoadJob(request.source, request.target, request.look),
    priority: request.priority,
    replaceKey: request.replaceKey,
    timeout: request.timeout,
    read: (Object? value) {
      final (:TransferableTypedData bytes, :EngineImage image) =
          value! as ({TransferableTypedData bytes, EngineImage image});
      return EngineImage(
        jpeg: bytes.materialize().asUint8List(),
        width: image.width,
        height: image.height,
        sourceFormat: image.sourceFormat,
        sourceWidth: image.sourceWidth,
        sourceHeight: image.sourceHeight,
        timings: image.timings,
      );
    },
  );

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) => submit<EdgeFinding>(
    FindEdgesJob(
      request.source,
      request.effort,
      refine: request.refine,
      withDetail: request.withDetail,
    ),
    priority: request.priority,
    replaceKey: request.replaceKey,
    timeout: request.timeout,
    read: (Object? value) => value! as EdgeFinding,
  );

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) => submit<FlatPage>(
    FlattenJob(request),
    priority: request.priority,
    replaceKey: request.replaceKey,
    timeout: request.timeout,
    read: (Object? value) {
      final (:TransferableTypedData bytes, :FlatPage page) =
          value! as ({TransferableTypedData bytes, FlatPage page});
      return page.withJpeg(bytes.materialize().asUint8List());
    },
  );

  /// Queues any worker job. The public methods and the tests use this.
  ScanTask<T> submit<T>(
    WorkerJob job, {
    required T Function(Object? value) read,
    ScanPriority priority = ScanPriority.normal,
    String? replaceKey,
    Duration timeout = const Duration(seconds: 20),
  }) {
    final _TypedTask<T> task = _TypedTask<T>(
      engine: this,
      id: _nextId++,
      job: job,
      priority: priority,
      replaceKey: replaceKey,
      timeout: timeout,
      read: read,
    );
    if (_disposed) {
      task.fail(ScanFailure.cancelled);
      return task;
    }
    if (replaceKey != null) {
      for (final _Task old in <_Task>[..._waiting, ?_running]) {
        if (old.replaceKey == replaceKey) _cancel(old);
      }
    }
    if (_waiting.length >= kMaxWaitingJobs) {
      // Make room for wanted work by dropping the newest background job.
      final int victim = _waiting.lastIndexWhere(
        (_Task t) => t.priority.index > priority.index,
      );
      if (victim < 0) {
        task.fail(ScanFailure.busy);
        return task;
      }
      _waiting.removeAt(victim).fail(ScanFailure.busy);
    }
    // First in, first out within one priority.
    final int at = _waiting.indexWhere(
      (_Task t) => t.priority.index > priority.index,
    );
    _waiting.insert(at < 0 ? _waiting.length : at, task);
    unawaited(_pump());
    return task;
  }

  Future<void> _pump() async {
    if (_running != null || _waiting.isEmpty || _disposed) return;
    final _Task task = _running = _waiting.removeAt(0);
    task.timer = Timer(task.timeout, () => _onTimeout(task));
    try {
      final _Worker worker = _worker ??= _start();
      final SendPort port = await worker.port.future;
      if (!identical(_running, task)) return;
      if (task.isSettled) {
        // Cancelled while the worker was starting.
        _finish(task, () {});
        return;
      }
      port.send((id: task.id, job: task.job));
    } catch (_) {
      _worker = null;
      _finish(task, () => task.fail(ScanFailure.workerLost));
    }
  }

  _Worker _start() {
    workersStarted++;
    final _Worker worker = _Worker();
    worker.messages.listen((Object? message) {
      if (message is SendPort) {
        worker.port.complete(message);
      } else if (message case (
        id: final int id,
        value: final Object? value,
        failure: final ScanFailure? failure,
      )) {
        final _Task? task = _running;
        if (task == null || task.id != id) return;
        _finish(
          task,
          () => failure == null ? task.complete(value) : task.fail(failure),
        );
      }
    });
    worker.exits.listen((_) {
      worker.close();
      if (!identical(_worker, worker)) return;
      _worker = null;
      if (!worker.port.isCompleted) {
        worker.port.completeError(const ScanException(ScanFailure.workerLost));
        return;
      }
      final _Task? task = _running;
      if (task != null) {
        _finish(task, () => task.fail(ScanFailure.workerLost));
      }
    });
    Isolate.spawn<SendPort>(
      _entryPoint,
      worker.messages.sendPort,
      onExit: worker.exits.sendPort,
      debugName: 'scan-engine',
    ).then<void>(
      (Isolate isolate) {
        worker.isolate = isolate;
        if (worker.closed) isolate.kill(priority: Isolate.immediate);
      },
      onError: (Object _) {
        if (!worker.port.isCompleted) {
          worker.port.completeError(
            const ScanException(ScanFailure.workerLost),
          );
        }
      },
    );
    return worker;
  }

  void _finish(_Task task, void Function() settle) {
    task.timer?.cancel();
    if (identical(_running, task)) _running = null;
    settle();
    unawaited(_pump());
  }

  void _onTimeout(_Task task) {
    if (!identical(_running, task)) return;
    _stopWorker();
    _finish(task, () => task.fail(ScanFailure.timeout));
  }

  void _cancel(_Task task) {
    if (_waiting.remove(task)) {
      task.fail(ScanFailure.cancelled);
      return;
    }
    if (!identical(_running, task)) return;
    // The caller hears at once. The worker stops at its next stage, and only
    // then does the next job start, so two bitmaps never overlap.
    task.fail(ScanFailure.cancelled);
    final _Worker? worker = _worker;
    if (worker != null && worker.port.isCompleted) {
      worker.port.future.then(
        (SendPort p) => p.send((cancelId: task.id)),
        onError: (_) {},
      );
    }
  }

  void _stopWorker() {
    final _Worker? worker = _worker;
    _worker = null;
    worker?.isolate?.kill(priority: Isolate.immediate);
    worker?.close();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final _Task task in <_Task>[..._waiting, ?_running]) {
      task.timer?.cancel();
      task.fail(ScanFailure.cancelled);
    }
    _waiting.clear();
    _running = null;
    _stopWorker();
  }
}

class _Worker {
  final ReceivePort messages = ReceivePort();
  final ReceivePort exits = ReceivePort();
  final Completer<SendPort> port = Completer<SendPort>();
  Isolate? isolate;
  bool closed = false;

  void close() {
    closed = true;
    messages.close();
    exits.close();
  }
}

abstract class _Task {
  _Task({
    required this.id,
    required this.job,
    required this.priority,
    required this.replaceKey,
    required this.timeout,
  });

  final int id;
  final WorkerJob job;
  final ScanPriority priority;
  final String? replaceKey;
  final Duration timeout;
  Timer? timer;

  bool get isSettled;
  void complete(Object? value);
  void fail(ScanFailure failure);
}

class _TypedTask<T> extends _Task implements ScanTask<T> {
  _TypedTask({
    required this._engine,
    required super.id,
    required super.job,
    required super.priority,
    required super.replaceKey,
    required super.timeout,
    required this._read,
  }) {
    // A cancelled result that nobody waits for is not an app error.
    _completer.future.ignore();
  }

  final IsolateScanEngine _engine;
  final T Function(Object? value) _read;
  final Completer<T> _completer = Completer<T>();

  @override
  Future<T> get result => _completer.future;

  @override
  void cancel() {
    if (!_completer.isCompleted) _engine._cancel(this);
  }

  @override
  bool get isSettled => _completer.isCompleted;

  @override
  void complete(Object? value) {
    if (!_completer.isCompleted) _completer.complete(_read(value));
  }

  @override
  void fail(ScanFailure failure) {
    if (!_completer.isCompleted) {
      _completer.completeError(ScanException(failure));
    }
  }
}
