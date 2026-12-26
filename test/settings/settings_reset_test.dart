import 'dart:async';
import 'dart:io';

import 'package:docscanner/app/app.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/onboarding/application/first_run_provider.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/application/settings_sub_providers.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/domain/email_rules.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'settings_harness.dart';

const Map<String, String> _saved = <String, String>{
  SettingKeys.appThemeChoice: 'dark',
  SettingKeys.homeRecentCount: '25',
  SettingKeys.pdfPageSize: 'legal',
  SettingKeys.firstRunOnboardingDone: 'true',
  SettingKeys.firstRunSignInHandled: 'true',
};

void main() {
  test(
    'Reset keeps documents, folders, tags, trash, emails, lock and flags',
    () async {
      final TempDirScope temp = await TempDirScope.create(
        prefix: 'settings_reset_',
      );
      addTearDown(temp.dispose);
      final File file = temp.file('app.sqlite');
      final DbLaunch app = DbLaunch(file);
      final AppDatabase db = app.db;
      final ProviderContainer c = app.container;

      final FolderRow folder =
          (await db.foldersDao.create(
                    name: 'Work',
                    colorKey: 'indigo',
                    iconKey: 'folder',
                  )
                  as DbWriteOk<FolderRow>)
              .value;
      final List<String> docs = <String>[
        for (final String title in <String>['Kept', 'Binned'])
          (await db.documentsDao.createWithPages(
                    title: title,
                    folderId: folder.id,
                    pages: const <NewPageInput>[],
                  )
                  as DbWriteOk<DocumentRow>)
              .value
              .id,
      ];
      final TagRow tag =
          (await db.tagsDao.create(name: 'Tax', colorKey: 'amber')
                  as DbWriteOk<TagRow>)
              .value;
      await db.tagsDao.assign(<String>[docs.first], tag.id);
      await db.trashDao.softDeleteDocuments(<String>[docs.last], nowMs: 1);
      Future<List<Map<String, Object?>>> library() async =>
          <Map<String, Object?>>[
            for (final String table in <String>[
              'folders',
              'documents',
              'pages',
              'tags',
              'document_tags',
            ])
              for (final row
                  in await db.customSelect('SELECT * FROM $table').get())
                <String, Object?>{'table': table, ...row.data},
          ];

      await db.settingsDao.setMany(_saved);
      await app.settle();
      c.read(savedEmailsProvider.notifier).add('kept@example.com');
      final List<SavedEmail> emails = c.read(savedEmailsProvider);
      final Object lock = c.read(appLockSettingsProvider);
      final List<Map<String, Object?>> before = await library();
      expect(before.length, greaterThanOrEqualTo(5));

      expect(await c.read(settingsProvider.notifier).resetSettings(), isTrue);

      expect(await db.settingsDao.getAll(), <String, String>{
        SettingKeys.firstRunOnboardingDone: 'true',
        SettingKeys.firstRunSignInHandled: 'true',
      });
      expect(await library(), before);
      expect(c.read(savedEmailsProvider), emails);
      expect(c.read(appLockSettingsProvider), lock);
      expect(c.read(firstRunProvider).onboardingDone, isTrue);
      expect(c.read(themeModeProvider), ThemeMode.system);
      expect(c.read(settingsProvider).recentOnHomeCount, 50);
      await app.close();

      final DbLaunch next = DbLaunch(file);
      await next.settle();
      expect(next.container.read(themeModeProvider), ThemeMode.system);
      expect(next.container.read(firstRunProvider).onboardingDone, isTrue);
      await next.close();
    },
  );

  test(
    'a pending edit is dropped and defaults show before storage answers',
    () async {
      final ControlledStore store = ControlledStore(_saved);
      final ManualScheduler scheduler = ManualScheduler();
      final ProviderContainer c = containerFor(store, scheduler: scheduler);
      addTearDown(c.dispose);
      await c.read(settingsCoordinatorProvider).idleForTest;
      c.read(settingsProvider.notifier).setAnalytics(true);

      final Future<bool> reset = c
          .read(settingsProvider.notifier)
          .resetSettings();
      expect(c.read(themeModeProvider), ThemeMode.system);
      expect(c.read(settingsProvider).analytics, isFalse);
      expect(scheduler.delays, isEmpty);
      expect(await reset, isTrue);
      expect(store.writes, isEmpty);
      expect(store.resets, 1);

      c.read(settingsProvider.notifier).setAnalytics(true);
      await c.read(settingsCoordinatorProvider).flush();
      expect(store.data[SettingKeys.appAnalyticsOptIn], 'true');
    },
  );

  test('a failed Reset brings every saved value back and reports it', () async {
    final ControlledStore store = ControlledStore(_saved)..failResets = true;
    final ProviderContainer c = containerFor(store);
    addTearDown(c.dispose);
    await c.read(settingsCoordinatorProvider).idleForTest;

    expect(await c.read(settingsProvider.notifier).resetSettings(), isFalse);
    expect(store.data, _saved);
    expect(c.read(themeModeProvider), ThemeMode.dark);
    expect(c.read(settingsProvider).recentOnHomeCount, 25);
    expect(c.read(libraryFailureQueueProvider), <Matcher>[
      isA<StorageFullFailure>(),
    ]);
  });

  test('Reset during the full load is not undone by the older read', () async {
    final ControlledStore store = ControlledStore(_saved)
      ..loadGate = Completer<Map<String, String>>();
    final ProviderContainer c = containerFor(store, boot: _saved);
    addTearDown(c.dispose);
    await c.read(settingsProvider.notifier).resetSettings();
    store.loadGate!.complete(_saved);
    await c.read(settingsCoordinatorProvider).idleForTest;
    expect(c.read(settingsProvider).themeChoice, ThemeChoice.system);
    expect(c.read(firstRunProvider).onboardingDone, isTrue);
  });

  testWidgets('the Reset Settings row resets after confirmation', (
    WidgetTester tester,
  ) async {
    final ControlledStore store = ControlledStore(_saved);
    final ProviderContainer c = containerFor(store, boot: _saved);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final Finder row = find.text('Reset Settings');
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();

    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.resets, 0);

    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('Reset')),
    );
    await tester.pumpAndSettle();
    expect(store.resets, 1);
    expect(c.read(settingsProvider).themeChoice, ThemeChoice.system);
    expect(find.text('Settings reset'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
