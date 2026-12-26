import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_provider.dart';
import 'package:docscanner/core/database/settings_selftest.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/dev/database/settings_dev_panel.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/data/database_settings_store.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import 'settings_harness.dart';
import 'package:docscanner/core/database/natural_order.dart';

const String _secret = 'Private client name';

void main() {
  test('self-test passes five steps and leaves saved settings alone', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    addTearDown(db.close);
    await db.settingsDao.set(SettingKeys.documentNameFormat, _secret);
    final SettingsSelfTestReport report = await runSettingsSelfTest(db);
    expect(report.failedStep, isNull);
    expect(report.passedSteps, <String>[
      'save',
      'update',
      'rejectInvalid',
      'reset',
      'rollback',
    ]);
    expect(await db.settingsDao.getAll(), <String, String>{
      SettingKeys.documentNameFormat: _secret,
    });
  });

  test('self-test names the failing step on a broken database', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    addTearDown(db.close);
    await db.customStatement('DROP TABLE app_settings');
    expect((await runSettingsSelfTest(db)).failedStep, 'save');
  });

  test(
    'no log line contains a setting value, saved, failed or reset',
    () async {
      final FakeLogger logger = FakeLogger();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetInstance);
      final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
      addTearDown(db.close);
      final ProviderContainer c = containerFor(
        DatabaseSettingsStore(db: db, writeQueue: SerialWriteQueue()),
      );
      addTearDown(c.dispose);
      final SettingsNotifier settings = c.read(settingsProvider.notifier);

      settings.setNewDocNameFormat(_secret);
      await c.read(settingsCoordinatorProvider).idleForTest;
      await settings.resetSettings();
      await db.customStatement('DROP TABLE app_settings');
      settings.setNewDocNameFormat(_secret);
      await c.read(settingsCoordinatorProvider).flush();
      expect(await settings.resetSettings(), isFalse);

      expect(logger.capturedEntries, isNotEmpty);
      expect(logger.ofLevel(LogLevel.warning), isNotEmpty);
      for (final LogEntry entry in logger.capturedEntries) {
        expect('${entry.message} ${entry.fields}', isNot(contains(_secret)));
      }
    },
  );

  testWidgets('dev panel lists key names but never values', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    await tester.runAsync(
      () => db.settingsDao.set(SettingKeys.documentNameFormat, _secret),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: SettingsDevPanel()),
          ),
        ),
      ),
    );
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    await settle();
    expect(find.text(SettingKeys.documentNameFormat), findsOneWidget);
    expect(find.textContaining(_secret), findsNothing);

    await tester.tap(find.text('Run settings self-test'));
    await settle();
    await settle();
    expect(find.text('rollback'), findsOneWidget);
    expect(find.text('FAIL'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
}
