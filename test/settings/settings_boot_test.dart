import 'dart:async';
import 'dart:io';

import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/bootstrap.dart';
import 'package:docscanner/app/bootstrap_settings.dart';
import 'package:docscanner/app/providers/boot_settings_loader.dart';
import 'package:docscanner/app/providers/production_overrides.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/config/app_version_info.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/database/database_provider.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/dev/demo_data_scope.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:docscanner/app/providers/vault_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import 'settings_harness.dart';

AppBootstrapResult _result([BootSettings boot = const BootSettings()]) =>
    AppBootstrapResult(
      env: AppEnvironment.prod,
      versionInfo: AppVersionInfo.fallback(),
      startupMillis: 0,
      bootSettings: boot,
    );

void main() {
  group('first-run routing', () {
    Future<String> landing(
      WidgetTester tester, {
      Map<String, String> boot = const <String, String>{},
      bool bootFailed = false,
      bool loadFails = false,
    }) async {
      final ProviderContainer c = ProviderContainer(
        overrides: [
          productionSettingsStoreProvider.overrideWithValue(
            ControlledStore(boot)..failLoads = loadFails,
          ),
          initialFirstFrameSettingsProvider.overrideWithValue(boot),
          initialFirstRunReadFailedProvider.overrideWithValue(bootFailed),
          disableStartupMaintenanceProvider.overrideWithValue(true),
          initialLocationOverrideProvider.overrideWithValue(AppRoutes.splash),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const DocScannerApp()),
      );
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pump(const Duration(milliseconds: 600));
      return c
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;
    }

    testWidgets('missing flag opens onboarding', (WidgetTester tester) async {
      expect(await landing(tester), AppRoutes.onboarding);
    });

    testWidgets('failed read opens Home', (WidgetTester tester) async {
      expect(
        await landing(tester, bootFailed: true, loadFails: true),
        AppRoutes.home,
      );
    });

    testWidgets('saved true opens Home', (WidgetTester tester) async {
      expect(
        await landing(
          tester,
          boot: <String, String>{
            SettingKeys.firstRunOnboardingDone: 'true',
            SettingKeys.firstRunProStartShown: 'true',
          },
        ),
        AppRoutes.home,
      );
    });

    testWidgets('closed before the Pro screen: it comes once more', (
      WidgetTester tester,
    ) async {
      expect(
        await landing(
          tester,
          boot: <String, String>{SettingKeys.firstRunOnboardingDone: 'true'},
        ),
        AppRoutes.proStart,
      );
    });

    testWidgets('saved false opens onboarding', (WidgetTester tester) async {
      expect(
        await landing(
          tester,
          boot: <String, String>{SettingKeys.firstRunOnboardingDone: 'false'},
        ),
        AppRoutes.onboarding,
      );
    });
  });

  testWidgets('the very first frame is dark when dark is saved', (
    WidgetTester tester,
  ) async {
    final ControlledStore store = ControlledStore()
      ..loadGate = Completer<Map<String, String>>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productionSettingsStoreProvider.overrideWithValue(store),
          initialFirstFrameSettingsProvider.overrideWithValue(<String, String>{
            SettingKeys.appThemeChoice: 'dark',
          }),
          disableStartupMaintenanceProvider.overrideWithValue(true),
        ],
        child: const DocScannerApp(),
      ),
    );
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  test(
    'boot read stops after its limit and logs only the failure kind',
    () async {
      final FakeLogger logger = FakeLogger();
      AppLogger.instance = logger;
      addTearDown(AppLogger.resetInstance);
      TestWidgetsFlutterBinding.ensureInitialized();

      Future<AppBootstrapResult> boot(BootstrapSettingsLoader loader) =>
          bootstrap(
            AppEnvironment.dev,
            installErrorHooks: false,
            versionLoader: () async => AppVersionInfo.fallback(),
            fontSetup: () async {},
            settingsLoader: loader,
            settingsTimeout: const Duration(milliseconds: 20),
          );
      final AppBootstrapResult slow = await boot(
        () => Completer<Map<String, String>>().future,
      );
      final AppBootstrapResult broken = await boot(
        () async =>
            throw const FileSystemException('secret', 'C:/private/a.db'),
      );
      expect(slow.bootSettings.readFailed, isTrue);
      expect(broken.bootSettings.readFailed, isTrue);
      expect(broken.bootSettings.values, isEmpty);
      expect(kBootSettingsTimeout, const Duration(seconds: 1));
      final String logs = logger.capturedEntries
          .map((LogEntry e) => '${e.message} ${e.fields}')
          .join('\n');
      expect(logs, contains('TimeoutException'));
      expect(logs, contains('FileSystemException'));
      expect(logs, isNot(contains('secret')));
      expect(logs, isNot(contains('private')));
    },
  );

  group('one production handle', () {
    late TempDirScope temp;
    const MethodChannel channel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      temp = await TempDirScope.create(prefix: 'settings_boot_');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => temp.dir.path);
      DatabaseOpener.productionOpenCount = 0;
    });
    tearDown(() async {
      await DatabaseOpener.closeActiveProduction();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await temp.dispose();
    });

    test(
      'boot, settings and library share it; restart keeps the edit',
      () async {
        final BootSettings fresh = await readBootSettings(
          loadProductionBootSettings,
          timeout: const Duration(seconds: 20),
        );
        expect(fresh.readFailed, isFalse);
        expect(fresh.values, isEmpty);
        final ProviderContainer first = ProviderContainer(
          overrides: productionOverrides(_result(fresh)),
        );
        final AppDatabase db = first.read(appDatabaseProvider);
        first.read(settingsProvider.notifier)
          ..setThemeChoice(ThemeChoice.dark)
          ..setAnalytics(true);
        expect(await db.settingsDao.getAll(), isEmpty);
        expect(DatabaseOpener.productionOpenCount, 1);

        // Disposal alone must save the pending edits before SQLite closes.
        first.dispose();
        await DatabaseOpener.closeActiveProduction();

        final BootSettings again = await readBootSettings(
          loadProductionBootSettings,
          timeout: const Duration(seconds: 20),
        );
        expect(again.values, <String, String>{
          SettingKeys.appThemeChoice: 'dark',
        });
        final ProviderContainer second = ProviderContainer(
          overrides: productionOverrides(_result(again)),
        );
        expect(second.read(settingsProvider).themeChoice, ThemeChoice.dark);
        await second.read(settingsCoordinatorProvider).idleForTest;
        expect(second.read(settingsProvider).analytics, isTrue);
        expect(DatabaseOpener.productionOpenCount, 2);
        second.dispose();
      },
    );

    test(
      'a file from before settings existed reads as a fresh install',
      () async {
        final File file = await DatabaseOpener.resolveProductionDatabaseFile();
        sqlite3.open(file.path)
          ..execute('PRAGMA user_version = 1')
          ..close();
        final List<int> bytes = await file.readAsBytes();
        final BootSettings boot = await readBootSettings(
          loadProductionBootSettings,
        );
        expect(boot.readFailed, isFalse);
        expect(boot.values, isEmpty);
        expect(await file.readAsBytes(), bytes);
      },
    );

    test(
      'a damaged or newer file, or no folder, counts as a failed read',
      () async {
        Future<bool> failed() async =>
            (await readBootSettings(loadProductionBootSettings)).readFailed;
        final File file = await DatabaseOpener.resolveProductionDatabaseFile();
        await file.writeAsString('not a database ' * 100);
        expect(await failed(), isTrue);
        await file.delete();
        sqlite3.open(file.path)
          ..execute('PRAGMA user_version = 99')
          ..close();
        expect(await failed(), isTrue);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              channel,
              (_) async => throw PlatformException(code: 'no_dir'),
            );
        expect(await failed(), isTrue);
        expect(DatabaseOpener.productionOpenCount, 0);
      },
    );

    testWidgets('the debug Demo switch closes and reopens real data', (
      WidgetTester tester,
    ) async {
      // Real data mode watches the network through this plugin channel.
      tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
        MockStreamHandler.inline(
          onListen: (_, MockStreamHandlerEventSink events) =>
              events.success(<String>['wifi']),
        ),
      );
      final DemoDataController demo = DemoDataController.instance;
      addTearDown(demo.resetForTest);
      Future<void> until(bool Function() done) async {
        for (int i = 0; i < 200 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 25));
        }
        expect(done(), isTrue);
      }

      bool mounted() => find.byType(DocScannerApp).evaluate().isNotEmpty;
      ProviderContainer scope() =>
          ProviderScope.containerOf(tester.element(find.byType(DocScannerApp)));

      demo.resetForTest(enabled: true);
      await tester.pumpWidget(DemoRootScope(bootstrapResult: _result()));
      await tester.pump(const Duration(seconds: 1));

      // Demo repositories create an unused lazy handle, so count per switch.
      int before = DatabaseOpener.productionOpenCount;
      demo.setDemoEnabled(false, targetRoute: AppRoutes.home);
      await tester.pump();
      await until(mounted);
      expect(DatabaseOpener.productionOpenCount, before + 1);
      // Still pending when the switch starts; closing must save it first.
      scope().read(settingsProvider.notifier).setThemeChoice(ThemeChoice.dark);

      demo.setDemoEnabled(true, targetRoute: AppRoutes.home);
      await tester.pump();
      await until(mounted);
      expect(
        scope().read(settingsProvider).themeChoice,
        isNot(ThemeChoice.dark),
      );

      before = DatabaseOpener.productionOpenCount;
      demo.setDemoEnabled(false, targetRoute: AppRoutes.home);
      await tester.pump();
      await until(mounted);
      expect(scope().read(themeModeProvider), ThemeMode.dark);
      expect(DatabaseOpener.productionOpenCount, before + 1);

      await tester.pumpWidget(const SizedBox());
      await until(() => !DatabaseOpener.hasActiveOrClosingProductionDb);
      await tester.pump(const Duration(seconds: 15));
    });
  });
}
