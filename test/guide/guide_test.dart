import 'dart:math' as math;

import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/utils/clock_provider.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/guide/application/guide_provider.dart';
import 'package:docscanner/features/guide/domain/guide_rules.dart';
import 'package:docscanner/features/guide/presentation/dialogs/pro_popup.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/legal/presentation/screens/legal_screen.dart';
import 'package:docscanner/features/premium/presentation/screens/premium_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';

/// Always draws [value].
class _Fixed implements math.Random {
  _Fixed(this.value);
  final int value;
  int draws = 0;
  @override
  int nextInt(int max) {
    draws++;
    return value;
  }

  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

class _Seen extends GuideNotifier {
  _Seen(this.openings);
  final int openings;
  @override
  GuideState build() => GuideState(openings: openings, isProStartShown: true);
}

void main() {
  final DateTime now = DateTime(2026, 6, 10, 12);

  test('cards change between openings and end for good', () {
    final List<HomeCard?> shown = <HomeCard?>[
      for (int i = 1; i <= HomeCard.values.length; i++)
        GuideRules.cardFor(i, const <HomeCard>{}),
    ];
    expect(shown.toSet(), HomeCard.values.toSet());
    expect(shown[0], isNot(shown[1]));
    for (int i = 1; i <= 40; i++) {
      expect(
        GuideRules.cardFor(i, const <HomeCard>{HomeCard.idCard}),
        isNot(HomeCard.idCard),
      );
    }
    expect(GuideRules.cardFor(3, HomeCard.values.toSet()), isNull);
    expect(
      GuideRules.cardFor(GuideRules.cardOpenings + 1, const <HomeCard>{}),
      isNull,
    );
  });

  test('popup: not early, not for Pro, three days apart', () {
    bool may(int opening, DateTime? last, {bool isPro = false}) =>
        GuideRules.popupMayCome(
          opening: opening,
          last: last,
          now: now,
          isPro: isPro,
        );
    expect(
      <bool>[for (int i = 1; i <= 4; i++) may(i, null)],
      <bool>[false, false, false, true],
    );
    expect(may(9, null, isPro: true), isFalse);
    expect(may(9, now.subtract(const Duration(days: 2, hours: 23))), isFalse);
    expect(may(9, now.subtract(const Duration(days: 3))), isTrue);
    expect(may(9, now.add(const Duration(days: 1))), isFalse);
    expect(may(9, now.add(const Duration(days: 400))), isTrue);
    expect(GuideRules.popupComes(_Fixed(0)), isTrue);
    expect(GuideRules.popupComes(_Fixed(1)), isFalse);
  });

  test('one opening per start, one decision per opening', () {
    final _Fixed random = _Fixed(1);
    final ProviderContainer c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        guideRandomProvider.overrideWithValue(random),
        guideProvider.overrideWith(() => _Seen(3)),
      ],
    );
    addTearDown(c.dispose);
    final GuideNotifier guide = c.read(guideProvider.notifier)
      ..noteOpening()
      ..noteOpening();
    expect(c.read(guideProvider).openings, 4);
    expect(guide.takePopup(), isFalse);
    expect(guide.takePopup(), isFalse);
    expect(random.draws, 1);
    expect(c.read(guideProvider).popupAt, isNull);
  });

  test('a card whose feature was used is gone at once', () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    final GuideNotifier guide = c.read(guideProvider.notifier)..noteOpening();
    final HomeCard card = c.read(guideProvider).card!;
    guide.markDone(card);
    expect(c.read(guideProvider).card, isNull);
    expect(c.read(guideProvider).done, <HomeCard>{card});
  });

  group('on Home', () {
    Future<ProviderContainer> open(
      WidgetTester tester, {
      required int openings,
      int draw = 0,
      bool isPro = false,
      String at = AppRoutes.home,
    }) async {
      final ProviderContainer c = createDemoContainer(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          guideRandomProvider.overrideWithValue(_Fixed(draw)),
          guideProvider.overrideWith(() => _Seen(openings)),
          if (isPro)
            isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
          routerProvider.overrideWithValue(createRouter(initialLocation: at)),
        ],
      );
      addTearDown(c.dispose);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: c.read(routerProvider),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('the popup comes after a moment and leads to Pro', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await open(tester, openings: 3);
      expect(find.byType(ProPopup), findsNothing);
      await tester.pump(GuideRules.popupAfter);
      await tester.pumpAndSettle();
      expect(find.byType(ProPopup), findsOneWidget);
      expect(c.read(guideProvider).popupAt, now);
      await tester.tap(find.text('See Pro'));
      await tester.pumpAndSettle();
      expect(find.byType(PremiumScreen), findsOneWidget);
    });

    testWidgets('no popup early, without luck or for Pro', (
      WidgetTester tester,
    ) async {
      for (final (int openings, int draw, bool isPro) in <(int, int, bool)>[
        (2, 0, false),
        (8, 1, false),
        (8, 0, true),
      ]) {
        await open(tester, openings: openings, draw: draw, isPro: isPro);
        await tester.pump(GuideRules.popupAfter);
        await tester.pumpAndSettle();
        expect(find.byType(ProPopup), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('no popup while something else is in front', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await open(tester, openings: 8);
      c.read(routerProvider).push(AppRoutes.settings);
      await tester.pumpAndSettle();
      await tester.pump(GuideRules.popupAfter);
      await tester.pumpAndSettle();
      expect(find.byType(ProPopup), findsNothing);
    });
  });

  for (final (Size size, double text) in const <(Size, double)>[
    (Size(320, 568), 2),
    (Size(412, 915), 1),
  ]) {
    testWidgets('Start like a Pro at $size: terms, links, Skip', (
      WidgetTester tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ProviderContainer c = createDemoContainer();
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(
            theme: AppTheme.dark,
            routerConfig: createRouter(initialLocation: AppRoutes.proStart),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Start like a Pro'), findsOneWidget);
      expect(c.read(guideProvider).isProStartShown, isTrue);
      expect(find.text('This payment is managed by Google'), findsOneWidget);
      for (final String link in <String>['Terms of Use', 'Privacy Policy']) {
        await tester.ensureVisible(find.text(link));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.text(link)).style!.decoration,
          TextDecoration.underline,
        );
        await tester.tap(find.text(link));
        await tester.pumpAndSettle();
        expect(find.byType(LegalScreen), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      // Home is not what is looked at here.
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = const Size(412, 915);
      await tester.pump();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }
}
