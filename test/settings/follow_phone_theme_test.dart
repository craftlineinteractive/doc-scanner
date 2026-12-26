import 'dart:io';

import 'package:docscanner/app/app.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'settings_harness.dart';

void main() {
  test('nothing stored follows the phone; Light and Dark stay chosen', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'theme_');
    addTearDown(temp.dispose);
    final File file = temp.file('t.sqlite');
    Future<ThemeMode> launch([ThemeChoice? choose]) async {
      final DbLaunch app = DbLaunch(file);
      await app.settle();
      final ThemeMode shown = app.container.read(themeModeProvider);
      if (choose != null) {
        app.container.read(settingsProvider.notifier).setThemeChoice(choose);
        await app.settle();
      }
      await app.close();
      return shown;
    }

    expect(await launch(), ThemeMode.system);
    expect(await launch(ThemeChoice.light), ThemeMode.system);
    expect(await launch(ThemeChoice.dark), ThemeMode.light);
    expect(await launch(), ThemeMode.dark);
  });

  testWidgets('the app turns dark and light with the phone', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: Consumer(
          builder: (_, WidgetRef ref, _) => MaterialApp(
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: ref.watch(themeModeProvider),
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    Brightness shown() =>
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness;
    await tester.pumpAndSettle();
    expect(shown(), Brightness.dark);
    expect(find.text('System default'), findsOneWidget);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(shown(), Brightness.light);

    c.read(settingsProvider.notifier).setThemeChoice(ThemeChoice.dark);
    await tester.pumpAndSettle();
    expect(shown(), Brightness.dark, reason: 'an own choice wins');
  });
}
