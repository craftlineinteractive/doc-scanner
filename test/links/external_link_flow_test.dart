import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/links/external_link_controller.dart';
import 'package:docscanner/app/links/linked_item_lookup.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/widgets/feedback/document_not_found_view.dart';
import 'package:docscanner/dev/debug_state_params.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:docscanner/features/document_viewer/presentation/screens/page_manager_screen.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/support/presentation/screens/feedback_screen.dart';
import 'package:docscanner/features/system_states/presentation/screens/not_found_screen.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:flutter/material.dart' hide LockState;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/test_app_helper.dart';

class _ReleaseMode extends DebugStatesEnabledNotifier {
  @override
  bool build() => false;
}

final List<Override> _release = <Override>[
  debugStatesEnabledProvider.overrideWith(_ReleaseMode.new),
];

const String _doc = 'docscanner:///viewer/pages?id=doc_1';

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A link that arrives while the app runs.
Future<void> _send(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', <String, Object?>{
        'location': link,
        'state': null,
      }),
    ),
    (_) {},
  );
  await _settle(tester);
}

/// Starts the app, optionally from a link.
Future<void> _start(
  WidgetTester tester, {
  String? link,
  String at = AppRoutes.home,
  bool demo = true,
  List<Override> overrides = const <Override>[],
}) async {
  if (link != null) {
    tester.platformDispatcher.defaultRouteNameTestValue = link;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  }
  final List<Override> all = <Override>[..._release, ...overrides];
  await tester.pumpWidget(
    demo
        ? buildDemoApp(initialLocation: at, overrides: all)
        : buildEmptyApp(initialLocation: at, overrides: all),
  );
  await _settle(tester);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

GoRouter _router(WidgetTester tester) =>
    _container(tester).read(routerProvider);

List<String> _stack(WidgetTester tester) => <String>[
  for (final RouteMatchBase m
      in _router(tester).routerDelegate.currentConfiguration.matches)
    m.matchedLocation,
];

Future<bool> _back(WidgetTester tester) async {
  final bool handled = await tester.binding.handlePopRoute();
  await _settle(tester);
  return handled;
}

List<Override> _flags({bool done = false, bool readFailed = false}) =>
    <Override>[
      initialFirstFrameSettingsProvider.overrideWithValue(<String, String>{
        if (done) SettingKeys.firstRunOnboardingDone: 'true',
        if (done) SettingKeys.firstRunProStartShown: 'true',
      }),
      initialFirstRunReadFailedProvider.overrideWithValue(readFailed),
    ];

void main() {
  group('closed app', () {
    testWidgets('a link waits for the splash, then sits on Home', (
      WidgetTester tester,
    ) async {
      await _start(
        tester,
        link: 'docscanner:///trash',
        at: AppRoutes.splash,
        demo: false,
        overrides: _flags(done: true),
      );
      expect(find.byType(TrashScreen), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      expect(find.byType(TrashScreen), findsOneWidget);
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);
      expect(await _back(tester), isTrue);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_router(tester).canPop(), isFalse);
    });

    testWidgets('unreadable flags go Home, then the link', (
      WidgetTester tester,
    ) async {
      await _start(
        tester,
        link: 'docscanner:///trash',
        at: AppRoutes.splash,
        demo: false,
        overrides: _flags(readFailed: true),
      );
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);
    });

    testWidgets('first run finishes every step first; latest link wins', (
      WidgetTester tester,
    ) async {
      await _start(
        tester,
        link: 'docscanner:///help',
        at: AppRoutes.splash,
        demo: false,
        overrides: _flags(),
      );
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.onboarding]);
      await _send(tester, 'docscanner:///trash');
      await tester.tap(find.text('Skip'));
      await _settle(tester);
      expect(_stack(tester).last, AppRoutes.permissions);
      await tester.tap(find.text('Not now'));
      await _settle(tester);
      expect(_stack(tester).last, AppRoutes.signIn);
      expect(find.byType(TrashScreen), findsNothing);
      await tester.tap(find.text('Skip for now'));
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.proStart]);
      expect(find.byType(TrashScreen), findsNothing);
      await tester.tap(find.text('Skip'));
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);

      await _back(tester);
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.home]);
    });

    testWidgets('a used link is not opened again after Android restores', (
      WidgetTester tester,
    ) async {
      await _start(tester, link: 'docscanner:///trash');
      expect(find.byType(TrashScreen), findsOneWidget);
      final TestRestorationData saved = await tester.getRestorationData();

      await tester.pumpWidget(const SizedBox());
      await tester.restoreFrom(saved);
      await _start(tester, link: 'docscanner:///trash');
      expect(_stack(tester), <String>[AppRoutes.home]);

      // A fresh start has no saved state, so the same link works again.
      await tester.pumpWidget(const SizedBox());
      await tester.restoreFrom(TestRestorationData.empty);
      await _start(tester, link: 'docscanner:///trash');
      expect(find.byType(TrashScreen), findsOneWidget);
    });

    testWidgets('plain paths, developer routes and bad links stay out', (
      WidgetTester tester,
    ) async {
      for (final (String link, bool message) in <(String, bool)>[
        ('/account/delete', true),
        ('/dev/database', true),
        ('docscanner:///dev/database', false),
        ('docscanner:///dev/gallery', false),
        ('docscanner:///drawer/signed-in', false),
        ('docscanner:///nope', true),
        ('docscanner:///%zz', true),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.restoreFrom(TestRestorationData.empty);
        await _start(tester, link: link);
        expect(_stack(tester), <String>[AppRoutes.home], reason: link);
        expect(
          find.byType(NotFoundScreen),
          message ? findsOneWidget : findsNothing,
          reason: link,
        );
        if (message) {
          await tester.tap(find.text('Go to Home'));
          await _settle(tester);
        }
        expect(find.byType(HomeScreen), findsOneWidget, reason: link);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('open app', () {
    testWidgets('the same link twice opens one screen; Back goes Home', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      await _send(tester, _doc);
      await _send(tester, _doc);
      expect(find.byType(PageManagerScreen), findsOneWidget);
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.pageManager]);
      await _send(tester, 'docscanner:///settings');
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.settings]);
      await _back(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('sensitive screens open the safe screen before them', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      // Flutter resolves `..` before the link arrives; the policy still holds.
      await _send(tester, 'docscanner:///settings/../app-lock/setup');
      expect(find.byType(SettingsScreen), findsOneWidget);
      await _send(tester, 'docscanner:///app-lock/verify?purpose=turnOff');
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('work screens keep their place until they are closed', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      for (final String route in <String>[
        AppRoutes.adjust,
        AppRoutes.reviewScan,
        AppRoutes.textToPdf,
        AppRoutes.camera,
      ]) {
        _router(tester).push(route);
        await _settle(tester);
        await _send(tester, 'docscanner:///help');
        await _send(tester, 'docscanner:///trash');
        expect(_stack(tester).last, route);
        expect(find.text(LinkMessages.waiting), findsOneWidget);
        _router(tester).pop();
        await _settle(tester);
        expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);
        await _back(tester);
        await tester.pump(const Duration(seconds: 5));
      }
    });

    testWidgets('a bad link never disturbs work and is not kept', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      _router(tester).push(AppRoutes.textToPdf);
      await _settle(tester);
      for (final String link in <String>[
        'docscanner:///nope',
        'docscanner:///dev/gallery',
      ]) {
        await _send(tester, link);
        expect(_stack(tester).last, AppRoutes.textToPdf);
        expect(find.text(LinkMessages.invalid), findsOneWidget);
      }
      _router(tester).pop();
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.home]);
      expect(find.byType(NotFoundScreen), findsNothing);
    });

    testWidgets('unsaved feedback asks first; staying keeps the text', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      _router(tester).push(AppRoutes.feedback);
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, 'My draft text');
      await tester.pump();
      await _send(tester, 'docscanner:///trash');
      expect(find.text('Discard'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await _settle(tester);
      expect(find.byType(FeedbackScreen), findsOneWidget);
      expect(find.text('My draft text'), findsOneWidget);

      await _back(tester);
      await tester.tap(find.text('Discard'));
      await _settle(tester);
      expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);
    });

    testWidgets('an open dialog or running job is left alone', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      showDialog<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(title: Text('Working')),
      ).ignore();
      await _settle(tester);
      await _send(tester, 'docscanner:///trash');
      expect(find.text('Working'), findsOneWidget);
      navigator.pop();
      await _settle(tester);
      expect(find.byType(TrashScreen), findsOneWidget);
    });

    testWidgets('a locked app opens the link only after unlocking', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      final ProviderContainer container = _container(tester);
      await container
          .read(appLockSettingsProvider.notifier)
          .enableWithPin('1234');
      container.read(lockStateProvider.notifier).onResumed(firstLaunch: true);
      await _settle(tester);
      expect(container.read(lockStateProvider).locked, isTrue);
      await _send(tester, 'docscanner:///trash');
      expect(_stack(tester), <String>[AppRoutes.home]);
      container.read(lockStateProvider.notifier).resetAll();
      await _settle(tester);
      expect(find.byType(TrashScreen), findsOneWidget);
    });
  });

  group('documents and folders', () {
    testWidgets('trashed and missing items say so and lead Home', (
      WidgetTester tester,
    ) async {
      await _start(tester);
      final ProviderContainer container = _container(tester);
      container.read(libraryStoreProvider.notifier).deleteDocuments(<String>{
        'doc_1',
      });
      await _settle(tester);
      expect(container.read(trashProvider).items, isNotEmpty);
      await _send(tester, _doc);
      expect(find.text(LinkMessages.documentInTrash), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);

      await _send(tester, 'docscanner:///viewer/pages?id=gone');
      expect(find.byType(DocumentNotFoundView), findsOneWidget);
      await _send(tester, 'docscanner:///folders/gone');
      expect(find.byType(DocumentNotFoundView), findsNothing);
      expect(find.byType(NotFoundScreen), findsOneWidget);
      await tester.tap(find.text('Go to Home'));
      await _settle(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_stack(tester), <String>[AppRoutes.home]);
    });

    testWidgets('a locked document stays shut unless the hook allows it', (
      WidgetTester tester,
    ) async {
      bool allow = false;
      final List<String> asked = <String>[];
      await _start(
        tester,
        overrides: <Override>[
          lockedLinkCheckProvider.overrideWithValue((document) async {
            asked.add(document.id);
            return allow;
          }),
        ],
      );
      _container(tester)
          .read(libraryStoreProvider.notifier)
          .setDocumentLocked(<String>{'doc_1'}, true);
      await _settle(tester);
      for (final String link in <String>[
        _doc,
        'docscanner:///viewer/saved?id=doc_1&page=2',
        'docscanner:///page-manager?id=doc_1',
      ]) {
        await _send(tester, link);
        expect(_stack(tester), <String>[AppRoutes.home], reason: link);
        expect(find.text(LinkMessages.locked), findsOneWidget);
      }
      expect(asked, hasLength(3));
      allow = true;
      await _send(tester, _doc);
      expect(find.byType(PageManagerScreen), findsOneWidget);
    });

    test('the locked hook refuses by default', () async {
      final ProviderContainer container = createDemoContainer();
      addTearDown(container.dispose);
      final document = container.read(libraryStoreProvider).documents.first;
      expect(
        await container.read(lockedLinkCheckProvider)(document),
        isFalse,
      );
    });
  });

  testWidgets('logs hold the kind only', (WidgetTester tester) async {
    final List<String> lines = <String>[];
    AppLogger.instance = AppLogger(debugPrinter: lines.add);
    addTearDown(AppLogger.resetInstance);
    await _start(tester);
    await _send(tester, 'docscanner:///viewer/pages?id=secret77');
    await _send(tester, 'docscanner:///secret77?q=secret77');
    final String log = lines.join('\n');
    expect(log, contains('External link'));
    expect(log, contains('document'));
    expect(log, isNot(contains('secret77')));
    expect(log, isNot(contains('docscanner://')));
  });

  testWidgets('demo and debug builds keep their developer links', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildDemoApp());
    await _settle(tester);
    await _send(tester, 'docscanner:///trash?state=empty');
    expect(find.text('Trash is empty'), findsOneWidget);
    expect(_stack(tester), <String>[AppRoutes.home, AppRoutes.trash]);
  });
}
