import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'redaction.dart';

/// Application severity levels for diagnostic logging.
enum LogLevel { debug, info, warning, error }

/// A single redacted log record stored in memory.
class LogEntry {
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.fields = const <String, Object?>{},
  });

  final DateTime timestamp;
  final LogLevel level;
  final String message;
  final Map<String, Object?> fields;
}

/// Privacy-safe in-memory application logger with a bounded ring buffer.
///
/// - [debug] and [info] logs are dropped when [isReleaseMode] is true.
/// - [warning] and [error] logs are redacted via [redact] and kept in a
///   300-entry FIFO in-memory buffer (never written to disk or network).
class AppLogger {
  AppLogger({
    this.isReleaseMode = kReleaseMode,
    this.maxEntries = 300,
    void Function(String)? debugPrinter,
    DateTime Function()? clock,
  }) : _debugPrinter = debugPrinter ?? debugPrint,
       _clock = clock ?? DateTime.now;

  /// Active shared logger instance (replaceable in tests via [resetInstance]).
  static AppLogger instance = AppLogger();

  /// Restores the default shared logger instance for test tearDown.
  static void resetInstance() {
    instance = AppLogger();
  }

  final int maxEntries;
  bool isReleaseMode;
  final void Function(String) _debugPrinter;
  final DateTime Function() _clock;
  final ListQueue<LogEntry> _ring = ListQueue<LogEntry>();

  void configure({required bool isReleaseMode}) {
    this.isReleaseMode = isReleaseMode;
  }

  /// Immutable snapshot of buffered warning/error entries, oldest first.
  List<LogEntry> get recentEntries => List<LogEntry>.unmodifiable(_ring);

  void clear() => _ring.clear();

  void d(String message, [Map<String, Object?> fields = const <String, Object?>{}]) {
    _emit(LogLevel.debug, message, fields);
  }

  void i(String message, [Map<String, Object?> fields = const <String, Object?>{}]) {
    _emit(LogLevel.info, message, fields);
  }

  void w(String message, [Map<String, Object?> fields = const <String, Object?>{}]) {
    _emit(LogLevel.warning, message, fields);
  }

  void e(String message, [Map<String, Object?> fields = const <String, Object?>{}]) {
    _emit(LogLevel.error, message, fields);
  }

  void _emit(
    LogLevel level,
    String message,
    Map<String, Object?> fields,
  ) {
    final bool isVerbose =
        level == LogLevel.debug || level == LogLevel.info;
    if (isReleaseMode && isVerbose) {
      return;
    }

    final String safeMessage = redact(message);
    final Map<String, Object?> safeFields = redactFields(fields);

    if (level == LogLevel.warning || level == LogLevel.error) {
      if (_ring.length >= maxEntries) {
        _ring.removeFirst();
      }
      _ring.addLast(
        LogEntry(
          timestamp: _clock(),
          level: level,
          message: safeMessage,
          fields: safeFields,
        ),
      );
    }

    if (!isReleaseMode) {
      final String fieldText = safeFields.isEmpty ? '' : ' $safeFields';
      _debugPrinter('[${level.name.toUpperCase()}] $safeMessage$fieldText');
    }
  }
}

/// Provides the active [AppLogger] instance to Riverpod consumers.
final Provider<AppLogger> appLoggerProvider = Provider<AppLogger>(
  (Ref ref) => AppLogger.instance,
);
