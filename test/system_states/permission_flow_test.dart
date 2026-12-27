import 'dart:async';

import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/widgets/feedback/permission_denied_view.dart';
import 'package:docscanner/features/camera/presentation/widgets/camera_viewfinder.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/system_states/application/permission_service_provider.dart';
import 'package:docscanner/features/system_states/data/permission_handler_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../helpers/fake_permission_platform.dart';
import '../helpers/test_app_helper.dart';

late FakePermissionPlatform _phone;

Future<void> _open(
  WidgetTester tester,
  String location, {
  bool demo = false,
}) async {
  final PermissionHandlerService service = PermissionHandlerService(
    platform: _phone,
    logger: AppLogger(debugPrinter: (_) {}),
  );
  final overrides = [
    productionPermissionServiceProvider.overrideWithValue(service),
  ];
  await tester.pumpWidget(
    demo
        ? buildDemoApp(initialLocation: location, overrides: overrides)
        : buildEmptyApp(initialLocation: location, overrides: overrides),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _leaveAndReturn(WidgetTester tester) async {
  for (final AppLifecycleState state in <AppLifecycleState>[
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await _settle(tester);
}

final Finder _viewfinder = find.byType(CameraViewfinder);
final Finder _denied = find.byType(PermissionDeniedView);

void main() {
  setUp(() => _phone = FakePermissionPlatform());

  testWidgets('app start asks for nothing', (WidgetTester tester) async {
    await _open(tester, AppRoutes.home);
    expect(_phone.requests, 0);
  });

  testWidgets('opening the camera asks once and shows it only when allowed', (
    WidgetTester tester,
  ) async {
    final Completer<void> dialog = Completer<void>();
    _phone.onRequest = () async {
      await dialog.future;
      return _phone.current = ph.PermissionStatus.granted;
    };
    await _open(tester, AppRoutes.camera);
    expect(_viewfinder, findsNothing);
    expect(_denied, findsNothing);
    dialog.complete();
    await _settle(tester);
    expect(_viewfinder, findsOneWidget);
    expect(_phone.requests, 1);
  });

  testWidgets('refuse, refuse again, open settings, allow there, return', (
    WidgetTester tester,
  ) async {
    _phone.answer(ph.PermissionStatus.denied, explainAfter: true);
    await _open(tester, AppRoutes.camera);
    expect(_denied, findsOneWidget);
    expect(_viewfinder, findsNothing);

    _phone.answer(ph.PermissionStatus.permanentlyDenied);
    expect(find.textContaining('Tap Allow camera'), findsOneWidget);
    await tester.tap(find.text('Allow camera'));
    await _settle(tester);
    expect(_phone.requests, 2);

    expect(find.textContaining('You can allow it in Settings'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(_phone.settingsOpened, 1);
    _phone.current = ph.PermissionStatus.granted;
    await _leaveAndReturn(tester);
    expect(_viewfinder, findsOneWidget);
    expect(_phone.requests, 2);
  });

  testWidgets('returning from settings without a change asks only once more', (
    WidgetTester tester,
  ) async {
    _phone
      ..current = ph.PermissionStatus.permanentlyDenied
      ..answer(ph.PermissionStatus.permanentlyDenied);
    await _open(tester, AppRoutes.camera);
    expect(_phone.requests, 1);
    await tester.tap(find.text('Open Settings'));
    await _leaveAndReturn(tester);
    expect(_phone.requests, 2);
    await _leaveAndReturn(tester);
    expect(_phone.requests, 2);
    expect(find.text('Open Settings'), findsOneWidget);
  });

  testWidgets('an expired "Only this time" read as permanent still asks', (
    WidgetTester tester,
  ) async {
    _phone
      ..current = ph.PermissionStatus.permanentlyDenied
      ..answer(ph.PermissionStatus.granted);
    await _open(tester, AppRoutes.camera);
    expect(_viewfinder, findsOneWidget);
  });

  testWidgets('access removed in the background closes the camera view', (
    WidgetTester tester,
  ) async {
    _phone.current = ph.PermissionStatus.granted;
    await _open(tester, AppRoutes.camera);
    expect(_viewfinder, findsOneWidget);
    _phone.current = ph.PermissionStatus.denied;
    await _leaveAndReturn(tester);
    expect(_viewfinder, findsNothing);
    expect(find.text('Allow camera'), findsOneWidget);
    expect(_phone.requests, 0);
  });

  testWidgets('a request the phone dropped does not leave a black screen', (
    WidgetTester tester,
  ) async {
    _phone.onRequest = () => Completer<ph.PermissionStatus>().future;
    await _open(tester, AppRoutes.camera);
    expect(_denied, findsNothing);
    await _leaveAndReturn(tester);
    expect(_denied, findsOneWidget);
  });

  testWidgets('settings that cannot open and failed requests say so', (
    WidgetTester tester,
  ) async {
    _phone.requestError = PlatformException(code: 'x');
    await _open(tester, AppRoutes.camera);
    expect(_denied, findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    _phone
      ..requestError = null
      ..settingsOpen = false
      ..answer(ph.PermissionStatus.permanentlyDenied);
    await tester.tap(find.text('Allow camera'));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Open Settings'));
    await _settle(tester);
    expect(find.textContaining('Permission disabled'), findsOneWidget);
  });

  testWidgets('first run: double tap asks once, refusing still reaches Home', (
    WidgetTester tester,
  ) async {
    final Completer<void> dialog = Completer<void>();
    _phone.onRequest = () async {
      await dialog.future;
      _phone.explain = true;
      return _phone.current = ph.PermissionStatus.denied;
    };
    await _open(tester, AppRoutes.permissions);
    expect(find.text('Optional'), findsOneWidget);
    await tester.tap(find.text('Allow Access'));
    await tester.tap(find.text('Allow Access'));
    dialog.complete();
    await _settle(tester);
    expect(_phone.requests, 1);
    expect(find.text('Denied'), findsOneWidget);
    expect(find.text('Allowed'), findsNothing);
    expect(
      find.textContaining('Tap Allow Access to try again'),
      findsOneWidget,
    );
    expect(find.textContaining('Turn it on in Settings'), findsNothing);
    expect(find.text('Allow Access'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await _settle(tester);
    await tester.tap(find.text('Skip for now'));
    await _settle(tester);
    await tester.tap(find.text('Skip'));
    await _settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_phone.requests, 1);
  });

  testWidgets('first run: allowing shows it for the camera only', (
    WidgetTester tester,
  ) async {
    _phone.answer(ph.PermissionStatus.granted);
    await _open(tester, AppRoutes.permissions);
    await tester.tap(find.text('Allow Access'));
    await tester.pump();
    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
    await _settle(tester);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('demo mode never asks the phone', (WidgetTester tester) async {
    await _open(tester, AppRoutes.camera, demo: true);
    expect(_viewfinder, findsOneWidget);
    await _leaveAndReturn(tester);
    expect(_phone.requests + _phone.statusReads, 0);
  });
}
