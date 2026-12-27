import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/data/in_memory_library_repository.dart';
import 'package:docscanner/app/bootstrap.dart';
import 'package:docscanner/app/providers/production_overrides.dart';
import 'package:docscanner/core/constants/app_config.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/features/about/presentation/screens/about_screen.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/support/application/support_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  late FlutterExceptionHandler? origFlutterOnError;
  late bool Function(Object, StackTrace)? origPlatformOnError;
  late ErrorWidgetBuilder origErrorBuilder;

  setUp(() {
    origFlutterOnError = FlutterError.onError;
    origPlatformOnError = PlatformDispatcher.instance.onError;
    origErrorBuilder = ErrorWidget.builder;
  });

  tearDown(() {
    FlutterError.onError = origFlutterOnError;
    PlatformDispatcher.instance.onError = origPlatformOnError;
    ErrorWidget.builder = origErrorBuilder;
    AppLogger.resetInstance();
  });

  test('bootstrap loads version from PackageInfo and falls back with warning', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'Doc Scanner',
      packageName: 'com.craftlineinteractive.docscanner',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    final AppBootstrapResult okResult = await bootstrap(AppEnvironment.prod);
    expect(okResult.versionInfo.isFallback, isFalse);
    expect(okResult.versionInfo.formattedVersion, 'Version 1.0.0 (1)');
    expect(okResult.warnings, isEmpty);

    final List<String> warnings = <String>[];
    final AppLogger logger = AppLogger(isReleaseMode: true);
    AppLogger.instance = logger;
    final AppBootstrapResult failResult = await bootstrap(
      AppEnvironment.prod,
      versionLoader: () async => throw StateError('platform error'),
      onWarning: warnings.add,
    );
    expect(failResult.versionInfo.isFallback, isTrue);
    expect(failResult.versionInfo.versionName, AppConfig.fallbackVersionName);
    expect(failResult.versionInfo.buildNumber, AppConfig.fallbackBuildNumber);
    expect(warnings, hasLength(1));
    expect(warnings.single, contains('packageInfo failed'));
    expect(logger.recentEntries.last.level, LogLevel.warning);
    expect(logger.recentEntries.last.message, contains('packageInfo failed'));
  });

  testWidgets('Screens and diagnostics show mocked PackageInfo version', (
    WidgetTester tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Doc Scanner',
      packageName: 'com.craftlineinteractive.docscanner',
      version: '2.4.5',
      buildNumber: '42',
      buildSignature: '',
    );

    late AppBootstrapResult result;
    await tester.runAsync(() async {
      result = await bootstrap(AppEnvironment.dev);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...productionOverrides(result),
          // Opening the real library is not what is looked at.
          libraryRepositoryProvider.overrideWith(
            (Ref ref) => InMemoryLibraryRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AboutScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Version 2.4.5 (42)'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...productionOverrides(result),
          // Opening the real library is not what is looked at.
          libraryRepositoryProvider.overrideWith(
            (Ref ref) => InMemoryLibraryRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: AppDrawer()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Doc Scanner v2.4.5'), findsOneWidget);
    expect(find.text('Build 42'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...productionOverrides(result),
          // Opening the real library is not what is looked at.
          libraryRepositoryProvider.overrideWith(
            (Ref ref) => InMemoryLibraryRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SplashScreen(auto: false),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Version 2.4.5'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...productionOverrides(result),
          // Opening the real library is not what is looked at.
          libraryRepositoryProvider.overrideWith(
            (Ref ref) => InMemoryLibraryRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Doc Scanner version 2.4.5'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Doc Scanner version 2.4.5'), findsOneWidget);

    final ProviderContainer container = ProviderContainer(
      overrides: productionOverrides(result),
    );
    addTearDown(container.dispose);
    final diagnostics = container.read(deviceInfoSourceProvider).read();
    expect(diagnostics.appVersion, '2.4.5');
    expect(diagnostics.build, '42');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    ErrorWidget.builder = origErrorBuilder;
  });
}
