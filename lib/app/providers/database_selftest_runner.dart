import '../../core/database/database_selftest.dart';
import 'selftest_database.dart';

/// Runs the SQLite self-test inside a rolled-back transaction at startup when
/// `DB_SELFTEST=true` and emits a single summary line with zero user data.
Future<void> runBootDatabaseSelfTest() async {
  try {
    final DbSelfTestReport report = await withSelfTestDatabase(
      runDatabaseSelfTest,
    );
    if (report.passed) {
      // Guarded behind compile-time const bool.fromEnvironment('DB_SELFTEST').
      // ignore: avoid_print
      print('DB_SELFTEST PASS schema=${report.schemaVersion}');
    } else {
      // Guarded behind compile-time const bool.fromEnvironment('DB_SELFTEST').
      // ignore: avoid_print
      print('DB_SELFTEST FAIL step=${report.failedStep}');
    }
  } catch (_) {
    // Guarded behind compile-time const bool.fromEnvironment('DB_SELFTEST').
    // ignore: avoid_print
    print('DB_SELFTEST FAIL step=open');
  }
}
