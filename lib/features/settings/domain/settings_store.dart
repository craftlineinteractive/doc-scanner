import 'dart:async';

import '../../../core/errors/app_failure.dart';

/// Pure persistence contract for key-value user settings and first-run flags.
abstract class SettingsStore {
  bool get isPersistent;

  Future<Map<String, String>> loadAll();

  /// Applies atomic batch updates: non-null values upsert; null removes.
  Future<void> write(Map<String, String?> changes);

  /// Atomically deletes every key except those in [preserveKeys].
  Future<void> resetExcept(Set<String> preserveKeys);

  Stream<Map<String, String>> watch();

  Future<void> dispose();
}

/// Default in-memory store used in Demo mode and un-overridden unit/widget tests.
class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([Map<String, String>? initial])
    : _data = Map<String, String>.from(initial ?? const <String, String>{});

  final Map<String, String> _data;
  final StreamController<Map<String, String>> _controller =
      StreamController<Map<String, String>>.broadcast();
  bool _disposed = false;

  static final RegExp _keyPattern = RegExp(r'^[a-z0-9._]{1,64}$');

  @override
  bool get isPersistent => false;

  Map<String, String> _snapshot() => Map<String, String>.unmodifiable(_data);

  @override
  Future<Map<String, String>> loadAll() async => _snapshot();

  @override
  Future<void> write(Map<String, String?> changes) async {
    for (final MapEntry<String, String?> e in changes.entries) {
      if (!_keyPattern.hasMatch(e.key)) {
        throw const AppException(AppFailure.invalidData());
      }
      final String? val = e.value;
      if (val != null && val.length > 4096) {
        throw const AppException(AppFailure.invalidData());
      }
    }
    if (changes.isEmpty) return;
    for (final MapEntry<String, String?> e in changes.entries) {
      if (e.value == null) {
        _data.remove(e.key);
      } else {
        _data[e.key] = e.value!;
      }
    }
    if (!_disposed && !_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Future<void> resetExcept(Set<String> preserveKeys) async {
    _data.removeWhere((String key, _) => !preserveKeys.contains(key));
    if (!_disposed && !_controller.isClosed) {
      _controller.add(_snapshot());
    }
  }

  @override
  Stream<Map<String, String>> watch() async* {
    yield _snapshot();
    yield* _controller.stream;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _controller.close();
  }
}
