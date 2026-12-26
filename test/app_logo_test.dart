import 'dart:io';

import 'package:docscanner/core/theme/app_colors.dart';
import 'package:docscanner/core/widgets/brand/app_logo.dart';
import 'package:docscanner/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const String _res = 'android/app/src/main/res';

void main() {
  testWidgets('the logo warms up and keeps one spoken label', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(warmUpAppLogo);
    await tester.pumpWidget(const MaterialApp(home: Center(child: AppLogo())));
    expect(find.bySemanticsLabel('Doc Scanner logo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final Size size in const <Size>[
    Size(360, 800),
    Size(320, 480),
    Size(800, 360),
  ]) {
    testWidgets(
      'splash logo sits mid-window at $size, as on the launch screen',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = const FakeViewPadding(top: 40, bottom: 24);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: SplashScreen(auto: false)),
          ),
        );
        final Rect logo = tester.getRect(find.byType(AppLogo));
        expect(logo.size, const Size(96, 96));
        expect(logo.center, size.center(Offset.zero));
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('launch screen colours match the app canvas', () {
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    expect(
      File('$_res/values/colors.xml').readAsStringSync(),
      contains('launch_canvas">${hex(AppColors.canvas)}<'),
    );
    expect(
      File('$_res/values-night/colors.xml').readAsStringSync(),
      contains('launch_canvas">${hex(AppColors.darkCanvas)}<'),
    );
  });
}
