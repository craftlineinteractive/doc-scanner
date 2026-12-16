import 'dart:async';
import 'package:docscanner/app/bootstrap.dart';
import 'package:docscanner/app/providers/production_overrides.dart';
import 'package:docscanner/core/config/app_version_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bootstrap falls back safely when steps fail or time out', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ErrorWidgetBuilder originalErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = originalErrorBuilder);

    final List<String> warnings = <String>[];
    final AppBootstrapResult result = await bootstrap(
      AppEnvironment.dev,
      stepTimeout: const Duration(milliseconds: 20),
      errorHooksSetup: () async => throw StateError('hook failure'),
      loggerSetup: () => Completer<void>().future,
      versionLoader: () async => throw Exception('version unavailable'),
      fontSetup: () => Completer<void>().future,
      onWarning: warnings.add,
    );

    expect(result.versionInfo.isFallback, isTrue);
    expect(result.warnings, hasLength(4));
    expect(warnings, hasLength(4));

    final ProviderContainer container = ProviderContainer(
      overrides: productionOverrides(result),
    );
    addTearDown(container.dispose);
    expect(container.read(appVersionProvider), AppVersionInfo.fallback());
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
