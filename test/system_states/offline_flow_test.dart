import 'package:docscanner/app/routes.dart';
import 'package:docscanner/features/backup/application/backup_controller.dart';
import 'package:docscanner/features/backup/domain/backup_status.dart';
import 'package:docscanner/features/drawer/application/drawer_providers.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/ocr_languages/application/ocr_language_providers.dart';
import 'package:docscanner/features/system_states/application/network_providers.dart';
import 'package:docscanner/features/system_states/domain/connectivity_service.dart';
import 'package:docscanner/features/system_states/domain/network_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';

const NetworkState _wifi = NetworkState(<NetworkTransport>{
  NetworkTransport.wifi,
});
const NetworkState _mobile = NetworkState(<NetworkTransport>{
  NetworkTransport.mobile,
});

/// Starts unknown, like the real service before the phone has answered.
class _UnknownNetwork implements ConnectivityService {
  @override
  NetworkState? get current => null;
  @override
  Stream<NetworkState> get changes => const Stream<NetworkState>.empty();
  @override
  Future<void> refresh() async {}
  @override
  Future<void> reportRequestFailure() async {}
  @override
  Future<void> dispose() async {}
}

final Finder _banner = find.textContaining("You're offline");

Future<InMemoryConnectivityService> _open(
  WidgetTester tester,
  String location, {
  NetworkState initial = NetworkState.offline,
  bool demo = false,
}) async {
  final InMemoryConnectivityService network = InMemoryConnectivityService(
    initial: initial,
  );
  addTearDown(network.dispose);
  final overrides = [
    productionConnectivityServiceProvider.overrideWithValue(network),
  ];
  await tester.pumpWidget(
    demo
        ? buildDemoApp(initialLocation: location, overrides: overrides)
        : buildEmptyApp(initialLocation: location, overrides: overrides),
  );
  await tester.pumpAndSettle();
  return network;
}

ProviderContainer _container(ConnectivityService network) {
  final ProviderContainer container = createEmptyContainer(
    overrides: [
      productionConnectivityServiceProvider.overrideWithValue(network),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  testWidgets('banner follows the network and its dismissal resets', (
    WidgetTester tester,
  ) async {
    final InMemoryConnectivityService network = await _open(
      tester,
      AppRoutes.home,
      initial: _wifi,
    );
    expect(_banner, findsNothing);

    network.setNetwork(NetworkState.offline);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss offline banner'));
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);

    network.setNetwork(_wifi);
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);
    network.setNetwork(NetworkState.offline);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);
  });

  testWidgets('screen readers get the message and the close button apart', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await _open(tester, AppRoutes.home);
    expect(
      tester.getSemantics(_banner),
      isSemantics(isLiveRegion: true, hasTapAction: false),
    );
    expect(
      tester.getSemantics(
        find.descendant(
          of: find.byTooltip('Dismiss offline banner'),
          matching: find.byType(InkWell),
        ),
      ),
      isSemantics(tooltip: 'Dismiss offline banner', hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('demo mode ignores the real network', (
    WidgetTester tester,
  ) async {
    await _open(tester, AppRoutes.home, demo: true);
    expect(_banner, findsNothing);
  });

  testWidgets('sign-in while offline can be skipped to Home', (
    WidgetTester tester,
  ) async {
    await _open(tester, AppRoutes.signIn);
    expect(find.text('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('sign-in returns by itself when the connection does', (
    WidgetTester tester,
  ) async {
    final InMemoryConnectivityService network = await _open(
      tester,
      AppRoutes.signIn,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);
    network.setNetwork(_mobile);
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  test('language downloads follow the shared rule', () {
    DownloadAttemptResult download(ConnectivityService network) =>
        _container(network).read(ocrLanguagesProvider.notifier).download('gu');

    expect(
      download(InMemoryConnectivityService(initial: _wifi)),
      DownloadAttemptResult.started,
    );
    expect(
      download(InMemoryConnectivityService(initial: _mobile)),
      DownloadAttemptResult.needsMobileDataConfirm,
    );
    expect(
      download(InMemoryConnectivityService(initial: NetworkState.offline)),
      DownloadAttemptResult.offline,
    );
    expect(
      download(_UnknownNetwork()),
      DownloadAttemptResult.needsMobileDataConfirm,
    );
  });

  test('backup follows the shared rule, also when resumed', () async {
    final InMemoryConnectivityService network = InMemoryConnectivityService();
    final ProviderContainer container = _container(network);
    container.read(drawerUserProvider.notifier).signIn();
    final BackupController backup = container.read(
      backupControllerProvider.notifier,
    );
    Matcher failed(BackupErrorKind kind) => isA<BackupError>().having(
      (BackupError e) => e.kind,
      'kind',
      kind,
    );

    backup.startBackup();
    expect(container.read(backupControllerProvider), isA<BackupRunning>());
    backup.pause();
    network.setNetwork(_mobile);
    await pumpEventQueue();
    backup.resume();
    expect(
      container.read(backupControllerProvider),
      failed(BackupErrorKind.waitingForWifi),
    );
    network.setNetwork(NetworkState.offline);
    await pumpEventQueue();
    backup.retryAfterError();
    expect(
      container.read(backupControllerProvider),
      failed(BackupErrorKind.unknown),
    );
  });
}
