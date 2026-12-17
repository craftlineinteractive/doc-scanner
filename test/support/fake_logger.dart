import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/logging/redaction.dart';

/// Capturing [AppLogger] double for tests that inspect emitted log records.
///
/// Records every log level (including debug and info) after passing messages
/// and fields through [redact] and [redactFields], without writing to console.
class FakeLogger extends AppLogger {
  FakeLogger({
    super.isReleaseMode = false,
    super.maxEntries = 300,
    super.clock,
  }) : super(debugPrinter: _noopPrinter);

  static void _noopPrinter(String _) {}

  final List<LogEntry> _captured = <LogEntry>[];

  /// All captured log entries across all severity levels, oldest first.
  List<LogEntry> get capturedEntries => List<LogEntry>.unmodifiable(_captured);

  /// Filters [capturedEntries] by severity [level].
  List<LogEntry> ofLevel(LogLevel level) =>
      _captured.where((LogEntry entry) => entry.level == level).toList();

  @override
  void clear() {
    super.clear();
    _captured.clear();
  }

  @override
  void d(
    String message, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    _record(LogLevel.debug, message, fields);
    super.d(message, fields);
  }

  @override
  void i(
    String message, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    _record(LogLevel.info, message, fields);
    super.i(message, fields);
  }

  @override
  void w(
    String message, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    _record(LogLevel.warning, message, fields);
    super.w(message, fields);
  }

  @override
  void e(
    String message, [
    Map<String, Object?> fields = const <String, Object?>{},
  ]) {
    _record(LogLevel.error, message, fields);
    super.e(message, fields);
  }

  void _record(LogLevel level, String message, Map<String, Object?> fields) {
    _captured.add(
      LogEntry(
        timestamp: DateTime.utc(2026, 11, 4),
        level: level,
        message: redact(message),
        fields: redactFields(fields),
      ),
    );
  }
}
