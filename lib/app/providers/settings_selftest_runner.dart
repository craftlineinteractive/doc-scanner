import '../../core/database/settings_selftest.dart';
import 'selftest_database.dart';

/// Runs the settings self-test at startup when `SETTINGS_SELFTEST=true` and
/// prints one summary line without any setting value.
Future<void> runBootSettingsSelfTest() async {
  final SettingsSelfTestReport report = await withSelfTestDatabase(
    runSettingsSelfTest,
  );
  // Guarded behind compile-time const bool.fromEnvironment('SETTINGS_SELFTEST').
  // ignore: avoid_print
  print(
    report.passed
        ? 'SETTINGS_SELFTEST PASS steps=${report.passedSteps.length}'
        : 'SETTINGS_SELFTEST FAIL step=${report.failedStep}',
  );
}
