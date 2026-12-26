import 'dart:async';
import 'package:docscanner/app/bootstrap.dart';
import 'package:docscanner/app/providers/production_overrides.dart';
import 'package:docscanner/core/config/app_version_info.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('bootstrap falls back safely when steps fail or time out', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final List<String> warnings = <String>[];
    final AppBootstrapResult result = await bootstrap(
      AppEnvironment.dev,
      stepTimeout: const Duration(milliseconds: 20),
      errorHooksSetup: () async => throw StateError('hook failure'),
      loggerSetup: () => Completer<void>().future,
      versionLoader: () async => throw Exception('version unavailable'),
      fontSetup: () => Completer<void>().future,
      logoSetup: () => Completer<void>().future,
      onWarning: warnings.add,
    );

    expect(result.versionInfo.isFallback, isTrue);
    expect(result.warnings, hasLength(5));
    expect(warnings, hasLength(5));

    final ProviderContainer container = ProviderContainer(
      overrides: productionOverrides(result),
    );
    addTearDown(container.dispose);
    expect(container.read(appVersionProvider), AppVersionInfo.fallback());
  });

  test('bootstrap installs error hooks before other steps and chains previous handlers', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bool flutterChainCalled = false;
    bool platformChainCalled = false;
    bool hookInstalledBeforeLoggerStep = false;

    final FlutterExceptionHandler? prior = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      flutterChainCalled = true;
    };
    PlatformDispatcher.instance.onError = (Object err, StackTrace st) {
      platformChainCalled = true;
      return true;
    };

    final AppLogger spy = AppLogger(isReleaseMode: true);
    AppLogger.instance = spy;

    await bootstrap(
      AppEnvironment.prod,
      loggerSetup: () async {
        hookInstalledBeforeLoggerStep =
            FlutterError.onError != null && FlutterError.onError != prior;
      },
    );

    expect(hookInstalledBeforeLoggerStep, isTrue);

    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('test C:\\Secret\\file.pdf')),
    );
    expect(flutterChainCalled, isTrue);
    expect(spy.recentEntries.last.level, LogLevel.error);
    expect(spy.recentEntries.last.message, isNot(contains('Secret')));

    final bool handled = PlatformDispatcher.instance.onError!(
      ArgumentError('token Bearer abc123xyz'),
      StackTrace.empty,
    );
    expect(handled, isTrue);
    expect(platformChainCalled, isTrue);
    expect(spy.recentEntries.last.message, isNot(contains('abc123xyz')));
  });

  testWidgets(
    'BootstrapFallbackApp renders Try again and retries on tap when bootstrap throws',
    (WidgetTester tester) async {
      final ErrorWidgetBuilder originalErrorBuilder = ErrorWidget.builder;
      try {
        int attempts = 0;
        late AppBootstrapResult recovered;
        bool showingFallback = true;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              if (showingFallback) {
                return BootstrapFallbackApp(
                  onRetry: () async {
                    attempts++;
                    recovered = await bootstrap(
                      AppEnvironment.prod,
                      versionLoader: () async => const AppVersionInfo(
                        versionName: '2.0.0',
                        buildNumber: '9',
                      ),
                    );
                    setState(() => showingFallback = false);
                  },
                );
              }
              return MaterialApp(
                home: Scaffold(
                  body: Text('Recovered ${recovered.versionInfo.versionName}'),
                ),
              );
            },
          ),
        );
        await tester.pump();

        expect(find.byType(BootstrapFallbackApp), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        await tester.runAsync(() async {
          await tester.tap(find.text('Try again'));
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        await tester.pump();

        expect(attempts, 1);
        expect(find.text('Recovered 2.0.0'), findsOneWidget);
      } finally {
        ErrorWidget.builder = originalErrorBuilder;
      }
    },
  );
}
