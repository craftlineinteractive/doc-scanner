import '../../core/database/app_database.dart';
import '../../core/database/database_opener.dart';
import '../../core/database/settings_selftest.dart';

/// Runs the settings self-test at startup when `SETTINGS_SELFTEST=true` and
/// prints one summary line without any setting value.
Future<void> runBootSettingsSelfTest() async {
  final AppDatabase db = DatabaseOpener.openProduction(track: false);
  try {
    final SettingsSelfTestReport report = await runSettingsSelfTest(db);
    // Guarded behind compile-time const bool.fromEnvironment('SETTINGS_SELFTEST').
    // ignore: avoid_print
    print(
      report.passed
          ? 'SETTINGS_SELFTEST PASS steps=${report.passedSteps.length}'
          : 'SETTINGS_SELFTEST FAIL step=${report.failedStep}',
    );
  } finally {
    await db.close();
  }
}
