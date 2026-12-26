import 'dart:async';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/settings_dao.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import 'package:docscanner/core/database/natural_order.dart';

void main() {
  late AppDatabase db;
  late SettingsDao dao;
  late FakeLogger fakeLogger;
  late AppLogger prevLogger;
  int tickMs = 1000000;
  int nextMs() => tickMs += 100;

  setUp(() {
    prevLogger = AppLogger.instance;
    fakeLogger = FakeLogger();
    AppLogger.instance = fakeLogger;
    tickMs = 1000000;
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    dao = SettingsDao(db, clockMs: nextMs);
  });

  tearDown(() async {
    await db.close();
    AppLogger.instance = prevLogger;
  });

  test('set, get, getMany, getAll, listKeys ordered, and remove work cleanly', () async {
    expect(await dao.get('app.theme_choice'), isNull);
    await dao.set('home.show_tags', 'true');
    await dao.set('app.theme_choice', 'dark');
    expect(await dao.get('app.theme_choice'), 'dark');
    expect(await dao.listKeys(), <String>['app.theme_choice', 'home.show_tags']);
    expect(await dao.getAll(), <String, String>{
      'app.theme_choice': 'dark',
      'home.show_tags': 'true',
    });
    expect(await dao.getMany(<String>['app.theme_choice', 'missing.key']), <String, String>{
      'app.theme_choice': 'dark',
    });
    await dao.remove('app.theme_choice');
    expect(await dao.get('app.theme_choice'), isNull);
    expect(await dao.countKeys(), 1);
  });

  test('setMany is atomic: one invalid key or value writes zero entries', () async {
    await dao.set('app.amoled', 'false');

    await expectLater(
      dao.setMany(<String, String>{
        'home.show_tags': 'true',
        'InvalidKeyUpper': 'x',
      }),
      throwsA(predicate((Object e) => e is AppException && e.failure is InvalidDataFailure)),
    );
    await expectLater(
      dao.setMany(<String, String>{
        'home.show_tags': 'true',
        'doc.too_long': 'a' * 4097,
      }),
      throwsA(predicate((Object e) => e is AppException && e.failure is InvalidDataFailure)),
    );

    expect(await dao.getAll(), <String, String>{'app.amoled': 'false'});
  });

  test('validates key rules (length 1..64, [a-z0-9._]) and 4096 value cap', () async {
    for (final String bad in <String>[
      '',
      'a' * 65,
      'app.Theme',
      'app/theme',
      'app theme',
      'app-theme',
    ]) {
      await expectLater(
        dao.set(bad, 'v'),
        throwsA(predicate((Object e) => e is AppException && e.failure is InvalidDataFailure)),
      );
    }
    await dao.set('k' * 64, 'v' * 4096);
    expect((await dao.get('k' * 64))?.length, 4096);
  });

  test('removeAllExcept preserves only listed keys in one transaction', () async {
    await dao.setMany(<String, String>{
      'app.theme_choice': 'dark',
      'home.show_tags': 'true',
      'first_run.onboarding_done': 'true',
      'first_run.sign_in_handled': 'false',
    });
    final int deleted = await dao.removeAllExcept(<String>[
      'first_run.onboarding_done',
      'first_run.permissions_handled',
      'first_run.sign_in_handled',
    ]);
    expect(deleted, 2);
    expect(await dao.getAll(), <String, String>{
      'first_run.onboarding_done': 'true',
      'first_run.sign_in_handled': 'false',
    });
  });

  test('watchAll emits sorted maps and logs never contain values', () async {
    final List<Map<String, String>> events = <Map<String, String>>[];
    final StreamSubscription<Map<String, String>> sub = dao.watchAll().listen(events.add);
    addTearDown(sub.cancel);

    await dao.set('z.secret_format', 'SUPER_SECRET_FMT_XYZ');
    await dao.set('a.secret_theme', 'SECRET_VAL_999');
    await pumpEventQueue();
    expect(events.last.keys.toList(), <String>['a.secret_theme', 'z.secret_format']);

    for (final entry in fakeLogger.capturedEntries) {
      final String combined = '${entry.message} ${entry.fields}';
      expect(combined.contains('SUPER_SECRET_FMT_XYZ'), isFalse);
      expect(combined.contains('SECRET_VAL_999'), isFalse);
    }
  });
}
