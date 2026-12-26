import '../errors/app_failure.dart';
import 'app_database.dart';
import 'daos/settings_dao.dart';

/// Outcome of [runSettingsSelfTest]; holds step names only, never values.
class SettingsSelfTestReport {
  const SettingsSelfTestReport({required this.passedSteps, this.failedStep});

  final List<String> passedSteps;
  final String? failedStep;

  bool get passed => failedStep == null;
}

class _Rollback implements Exception {
  const _Rollback();
}

/// Exercises save, update, invalid-batch rejection and Reset on `app_settings`
/// inside a rolled-back transaction, then checks nothing was left behind.
Future<SettingsSelfTestReport> runSettingsSelfTest(AppDatabase db) async {
  const String kept = 'selftest.kept';
  const String cleared = 'selftest.cleared';
  final SettingsDao dao = db.settingsDao;
  final List<String> passed = <String>[];
  String step = 'save';

  void check(bool ok) {
    if (!ok) throw StateError(step);
    passed.add(step);
  }

  try {
    try {
      await db.transaction<void>(() async {
        await dao.setMany(<String, String>{kept: 'a', cleared: 'b'});
        check((await dao.getMany(<String>[kept, cleared])).length == 2);

        step = 'update';
        await dao.set(cleared, 'c');
        check(await dao.get(cleared) == 'c');

        step = 'rejectInvalid';
        bool rejected = false;
        try {
          await dao.setMany(<String, String>{cleared: 'd', 'Not Valid': 'x'});
        } on AppException {
          rejected = true;
        }
        check(rejected && await dao.get(cleared) == 'c');

        step = 'reset';
        await dao.removeAllExcept(<String>[kept]);
        final Map<String, String> left = await dao.getAll();
        check(left.length == 1 && left[kept] == 'a');

        throw const _Rollback();
      });
    } on _Rollback {
      // Expected: restores the user's real settings.
    }
    step = 'rollback';
    check((await dao.getMany(<String>[kept, cleared])).isEmpty);
    return SettingsSelfTestReport(passedSteps: passed);
  } catch (_) {
    return SettingsSelfTestReport(passedSteps: passed, failedStep: step);
  }
}
