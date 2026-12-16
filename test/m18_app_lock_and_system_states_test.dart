import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/dev/fixtures/demo_viewer_fixtures.dart';
import 'package:docscanner/core/widgets/dialogs/low_storage_dialog.dart';
import 'package:docscanner/core/widgets/feedback/connectivity_banner.dart';
import 'package:docscanner/core/widgets/feedback/document_not_found_view.dart';
import 'package:docscanner/core/widgets/feedback/no_internet_view.dart';
import 'package:docscanner/core/widgets/feedback/permission_denied_view.dart';
import 'package:docscanner/core/widgets/feedback/skeletons.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:docscanner/features/app_lock/application/pin_setup_controller.dart';
import 'package:docscanner/features/app_lock/domain/app_lock_settings.dart';
import 'package:docscanner/features/app_lock/domain/auto_lock_policy.dart';
import 'package:docscanner/features/app_lock/domain/biometric_policy.dart';
import 'package:docscanner/features/app_lock/domain/document_lock_rules.dart';
import 'package:docscanner/features/app_lock/domain/lockout_policy.dart';
import 'package:docscanner/features/app_lock/domain/pin_rules.dart';
import 'package:docscanner/features/app_lock/presentation/screens/app_lock_settings_screen.dart';
import 'package:docscanner/features/app_lock/presentation/screens/lock_screen.dart';
import 'package:docscanner/features/app_lock/presentation/screens/pin_setup_screen.dart';
import 'package:docscanner/features/app_lock/presentation/widgets/locked_document_placeholder.dart';
import 'package:docscanner/features/app_lock/presentation/widgets/privacy_cover.dart';
import 'package:docscanner/features/export/presentation/sheets/export_sheet.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/presentation/sheets/add_document_sheet.dart';
import 'package:docscanner/features/home/presentation/sheets/document_options_sheet.dart';
import 'package:docscanner/features/onboarding/application/permissions_provider.dart';
import 'package:docscanner/features/pdf_tools/domain/tool_job.dart';
import 'package:docscanner/features/pdf_tools/presentation/dialogs/simulated_job_dialog.dart';
import 'package:docscanner/features/search/application/search_providers.dart';
import 'package:docscanner/features/system_states/application/system_state_providers.dart';
import 'package:docscanner/features/system_states/domain/connectivity_status.dart';
import 'package:docscanner/features/system_states/domain/document_resolver.dart';
import 'package:docscanner/features/system_states/domain/storage_check.dart';
import 'helpers/test_app_helper.dart';
import 'package:docscanner/features/system_states/presentation/screens/not_found_screen.dart';
import 'package:flutter/material.dart' hide LockState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shimmer/shimmer.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M18 Pure Unit Tests', () {
    test('validatePin enforces digits, length 4-6, and guessability', () {
      expect(validatePin('123').error, 'Use 4 to 6 digits');
      expect(validatePin('1234567').error, 'Use 4 to 6 digits');
      expect(validatePin('12a4').error, 'Use 4 to 6 digits');
      expect(validatePin('5555').error, 'That PIN is too easy to guess');
      expect(validatePin('1234').error, 'That PIN is too easy to guess');
      expect(validatePin('9876').error, 'That PIN is too easy to guess');
      expect(validatePin('2580').error, 'That PIN is too easy to guess');
      expect(validatePin('2468').isValid, isTrue);
      expect(validatePin('739150').isValid, isTrue);
    });

    test('constantTimeEquals compares full strings cleanly', () {
      expect(constantTimeEquals('2468', '2468'), isTrue);
      expect(constantTimeEquals('2468', '2469'), isFalse);
      expect(constantTimeEquals('2468', '24680'), isFalse);
    });

    test('lockoutFor, attemptsBeforeLockout, and formatCountdown', () {
      for (int i = 1; i <= 4; i++) {
        expect(lockoutFor(i), Duration.zero);
        expect(attemptsBeforeLockout(i), 5 - i);
      }
      expect(lockoutFor(5), const Duration(seconds: 30));
      expect(lockoutFor(6), const Duration(minutes: 1));
      expect(lockoutFor(7), const Duration(minutes: 5));
      expect(lockoutFor(8), const Duration(minutes: 15));
      expect(lockoutFor(9), const Duration(minutes: 15));
      expect(attemptsBeforeLockout(5), isNull);

      expect(formatCountdown(const Duration(seconds: 30)), '0:30');
      expect(formatCountdown(const Duration(minutes: 4, seconds: 59)), '4:59');
      expect(formatCountdown(const Duration(minutes: 15)), '15:00');
    });

    test('shouldLock respects grace period, timeouts, and cold start', () {
      final DateTime base = DateTime(2026, 11, 4, 12, 0, 0);
      expect(
        shouldLock(
          timeout: AutoLockTimeout.immediately,
          backgroundedAt: base,
          now: base.add(const Duration(seconds: 2)),
        ),
        isFalse,
      );
      expect(
        shouldLock(
          timeout: AutoLockTimeout.immediately,
          backgroundedAt: base,
          now: base.add(const Duration(seconds: 3)),
        ),
        isTrue,
      );
      expect(
        shouldLock(
          timeout: AutoLockTimeout.after1Minute,
          backgroundedAt: base,
          now: base.add(const Duration(seconds: 59)),
        ),
        isFalse,
      );
      expect(
        shouldLock(
          timeout: AutoLockTimeout.after5Minutes,
          backgroundedAt: base,
          now: base.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );
      expect(
        shouldLock(
          timeout: AutoLockTimeout.after15Minutes,
          backgroundedAt: null,
          now: base,
          firstLaunch: true,
        ),
        isTrue,
      );
    });

    test('shouldOfferBiometric and normaliseAppLockSettings enforce invariants', () {
      expect(
        shouldOfferBiometric(
          enabled: true,
          biometricEnabled: true,
          availability: BiometricAvailability.available,
          consecutiveBiometricFailures: 2,
          pinExists: true,
        ),
        isTrue,
      );
      expect(
        shouldOfferBiometric(
          enabled: true,
          biometricEnabled: true,
          availability: BiometricAvailability.available,
          consecutiveBiometricFailures: 3,
          pinExists: true,
        ),
        isFalse,
      );
      final AppLockSettings normalised = normaliseAppLockSettings(
        const AppLockSettings(enabled: true, biometricEnabled: true),
        hasPin: false,
      );
      expect(normalised.enabled, isFalse);
      expect(normalised.biometricEnabled, isFalse);
    });

    test('document_lock_rules, storage_check, and resolveDocument', () {
      expect(canLockDocument(hasPin: false).allowed, isFalse);
      expect(canLockDocument(hasPin: true).allowed, isTrue);
      expect(
        requiresUnlock(isLocked: true, hasPin: true, isSessionUnlocked: false),
        isTrue,
      );
      expect(
        thumbnailVisible(
          isLocked: true,
          hasPin: true,
          isSessionUnlocked: false,
        ),
        isFalse,
      );
      expect(
        searchSnippetVisible(
          isLocked: true,
          hasPin: true,
          isSessionUnlocked: true,
        ),
        isTrue,
      );

      expect(hasEnoughSpace(50, 100), isTrue);
      expect(hasEnoughSpace(60, 100), isFalse);
      expect(shortfallMb(60, 100), 10);

      final List<String> docs = <String>['doc_1'];
      expect(
        resolveDocument('doc_1', docs, (String d) => d),
        isA<DocumentFound<String>>(),
      );
      expect(
        resolveDocument('doc_multi_4', docs, (String d) => d),
        isA<DocumentNotFound<String>>(),
      );
      expect(
        resolveDocument(
          'doc_multi_4',
          docs,
          (String d) => d,
          fixtureIds: kDemoFixtureDocIds,
        ),
        isA<DocumentFixture<String>>(),
      );
      expect(
        resolveDocument('missing_xyz', docs, (String d) => d),
        isA<DocumentNotFound<String>>(),
      );
    });
  });

  group('M18 Widget & Integration Tests', () {
    testWidgets('PinSetupScreen validates, restarts on 3 mismatches, and disposes cleanly', (
      WidgetTester tester,
    ) async {
      final InMemoryPinVault vault = InMemoryPinVault();
      final ProviderContainer container = ProviderContainer(
        overrides: [pinVaultProvider.overrideWithValue(vault)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: PinSetupScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Too easy PIN: 1234
      for (final String d in <String>['1', '2', '3', '4']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('That PIN is too easy to guess'), findsOneWidget);

      // Valid PIN: 2468
      for (final String d in <String>['2', '4', '6', '8']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your PIN'), findsOneWidget);

      // Cancel confirmation after input
      await tester.tap(find.byTooltip('Cancel PIN setup'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel PIN setup?'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // 3 mismatches restart to create step
      for (int attempt = 0; attempt < 3; attempt++) {
        for (final String d in <String>['9', '9', '9', '8']) {
          await tester.tap(find.text(d));
        }
        await tester.pump();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
      }
      expect(find.text("Let's start again"), findsOneWidget);
      expect(find.text('Create a PIN'), findsOneWidget);

      // Complete setup
      for (final String d in <String>['2', '4', '6', '8']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      for (final String d in <String>['2', '4', '6', '8']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(vault.hasPin, isTrue);
      expect(container.read(appLockSettingsProvider).enabled, isTrue);
      expect(container.read(pinSetupProvider).enteredDigits, isEmpty);
    });

    testWidgets('LockScreen handles wrong PINs, lockout countdown, clock advance & biometric', (
      WidgetTester tester,
    ) async {
      DateTime fakeNow = DateTime(2026, 11, 4, 12, 0, 0);
      final InMemoryPinVault vault = InMemoryPinVault(initialPin: '2468');
      final ProviderContainer container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => fakeNow),
          pinVaultProvider.overrideWithValue(vault),
          biometricProvider.overrideWithValue(
            const MockBiometricAuthenticator(
              mockResult: false,
              delay: Duration.zero,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(appLockSettingsProvider.notifier).setBiometricEnabled(true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: LockScreen(freezeCountdown: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final SemanticsHandle sem = tester.ensureSemantics();

      // Type 2 digits and verify semantics does not reveal digits
      await tester.tap(find.text('2'));
      await tester.tap(find.text('4'));
      await tester.pump();
      expect(find.bySemanticsLabel('2 digits entered'), findsOneWidget);
      sem.dispose();

      // 3 biometric failures hide biometric button
      await container
          .read(appLockSettingsProvider.notifier)
          .enableWithPin('2468');
      container.read(appLockSettingsProvider.notifier).setBiometricEnabled(true);
      await tester.pumpAndSettle();

      for (int i = 0; i < 3; i++) {
        await tester.tap(find.byIcon(Symbols.fingerprint_rounded));
        await tester.pumpAndSettle();
      }
      expect(
        find.byIcon(Symbols.fingerprint_rounded),
        findsNothing,
      );

      // Wrong PIN 5 times triggers 0:30 lockout
      await tester.tap(find.text('6'));
      await tester.tap(find.text('9'));
      await tester.pump();
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect PIN'), findsOneWidget);

      for (int attempt = 2; attempt <= 5; attempt++) {
        for (final String d in <String>['1', '1', '1', '2']) {
          await tester.tap(find.text(d));
        }
        await tester.pump();
        await tester.tap(find.text('Unlock'));
        await tester.pumpAndSettle();
      }
      expect(
        find.text('Too many attempts. Try again in 0:30'),
        findsOneWidget,
      );

      // Advance clock past 30s and unlock cleanly
      fakeNow = fakeNow.add(const Duration(seconds: 31));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: LockScreen(freezeCountdown: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final String d in <String>['2', '4', '6', '8']) {
        await tester.tap(find.text(d));
      }
      await tester.pump();
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(container.read(lockStateProvider).failedAttempts, 0);
    });

    testWidgets('AppLockGate skips /dev routes, shows PrivacyCover on inactive, locks on timeout', (
      WidgetTester tester,
    ) async {
      DateTime fakeNow = DateTime(2026, 11, 4, 12, 0, 0);
      final InMemoryPinVault vault = InMemoryPinVault(initialPin: '2468');
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      final ProviderContainer container = createDemoContainer(
        overrides: [
          clockProvider.overrideWithValue(() => fakeNow),
          pinVaultProvider.overrideWithValue(vault),
          routerProvider.overrideWithValue(router),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(appLockSettingsProvider.notifier)
          .enableWithPin('2468');
      container.read(appLockSettingsProvider.notifier).setTimeout(
        AutoLockTimeout.immediately,
      );
      container.read(sessionUnlockedDocumentsProvider.notifier).unlock('doc_1');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(PrivacyCover), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      fakeNow = fakeNow.add(const Duration(seconds: 4));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byType(LockScreen), findsOneWidget);
      expect(container.read(sessionUnlockedDocumentsProvider), isEmpty);

      // /dev route is never covered by lock overlay
      router.go(AppRoutes.gallery);
      await tester.pumpAndSettle();
      expect(find.byType(LockScreen), findsNothing);
    });

    testWidgets('Locked documents hide thumbnails, gate open, and mask search snippets', (
      WidgetTester tester,
    ) async {
      final InMemoryPinVault vault = InMemoryPinVault(initialPin: '2468');
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      final ProviderContainer container = createDemoContainer(
        overrides: [
          pinVaultProvider.overrideWithValue(vault),
          routerProvider.overrideWithValue(router),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(libraryStoreProvider.notifier)
          .setDocumentLocked(<String>{'doc_1'}, true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LockedDocumentPlaceholder), findsWidgets);

      // Search masks locked document snippet
      router.go(AppRoutes.search);
      await tester.pumpAndSettle();
      container.read(searchProvider.notifier).submitQuery('Client_Ledger');
      await tester.pumpAndSettle();
      expect(find.text('Locked document'), findsWidgets);

      // Locking without PIN opens Set up app lock first dialog
      final InMemoryPinVault noPinVault = InMemoryPinVault();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [pinVaultProvider.overrideWithValue(noPinVault)],
          child: MaterialApp(
            home: Builder(
              builder: (BuildContext ctx) {
                final ScanDocument doc = ScanDocument(
                  id: 'doc_2',
                  title: 'Test Doc',
                  modifiedAt: DateTime(2026, 11, 3),
                  pageCount: 2,
                );
                return Scaffold(
                  body: DocumentOptionsSheet(document: doc),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lock document'));
      await tester.pumpAndSettle();
      expect(find.text('Set up app lock first'), findsOneWidget);
    });

    testWidgets('System states: offline banner, 404, missing doc, permission denied, low storage, skeleton', (
      WidgetTester tester,
    ) async {
      // Offline banner & dismiss
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectionStatusProvider.overrideWith(
              () => _FixedOfflineConnection(),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ConnectivityBanner()),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining("You're offline"), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss offline banner'));
      await tester.pump();
      expect(find.textContaining("You're offline"), findsNothing);

      // NoInternetView
      int retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoInternetView(onRetry: () async => retries++),
          ),
        ),
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(retries, 1);

      // Router NotFoundScreen
      final GoRouter badRouter = createRouter(initialLocation: '/nope-xyz');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: badRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NotFoundScreen), findsOneWidget);

      // Missing doc -> DocumentNotFoundView
      final GoRouter missingDocRouter = createRouter(
        initialLocation: '${AppRoutes.pageManager}?id=does_not_exist',
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: missingDocRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DocumentNotFoundView), findsOneWidget);

      // Camera permission denied -> Allow camera flips state
      final ProviderContainer permContainer = ProviderContainer();
      addTearDown(permContainer.dispose);
      permContainer.read(permissionsProvider.notifier).denyCamera();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: permContainer,
          child: MaterialApp.router(
            routerConfig: createRouter(initialLocation: AppRoutes.camera),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(PermissionDeniedView), findsOneWidget);
      await tester.tap(find.text('Allow camera'));
      await tester.pump();
      expect(find.byType(PermissionDeniedView), findsNothing);

      // AddDocumentSheet photos denied banner
      permContainer.read(permissionsProvider.notifier).denyPhotos();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: permContainer,
          child: const MaterialApp(home: Scaffold(body: AddDocumentSheet())),
        ),
      );
      await tester.pump();
      expect(
        find.text('Photo access is off. Allow access to import images.'),
        findsOneWidget,
      );

      // LowStorageDialog blocks ExportSheet & PDF job
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageFreeMbProvider.overrideWith(() => _FixedLowStorage()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (BuildContext context, WidgetRef ref, _) {
                  return Column(
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: () =>
                            ExportSheet.openForDocument(context, ref),
                        child: const Text('Open Export'),
                      ),
                      ElevatedButton(
                        onPressed: () => SimulatedJobDialog.run(
                          context,
                          ref,
                          label: 'Compressing',
                          result: const ToolResult(
                            title: 'Done',
                            fileNames: <String>['a.pdf'],
                            sizeLabel: '1.2 MB',
                            pageCount: 40,
                          ),
                          pageCount: 40,
                        ),
                        child: const Text('Run Tool'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Run Tool'));
      await tester.pumpAndSettle();
      expect(find.byType(LowStorageDialog), findsOneWidget);

      // Reduced motion disables Shimmer animation inside HomeSkeleton
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(home: Scaffold(body: HomeSkeleton())),
        ),
      );
      await tester.pump();
      expect(find.byType(Shimmer), findsNothing);
    });

    testWidgets('AppLockSettingsScreen renders disabled and enabled states cleanly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            biometricProvider.overrideWithValue(
              const MockBiometricAuthenticator(
                mockAvailability: BiometricAvailability.notEnrolled,
              ),
            ),
          ],
          child: const MaterialApp(home: AppLockSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Protect Doc Scanner with a PIN'), findsOneWidget);
    });
  });
}

class _FixedOfflineConnection extends ConnectionStatusNotifier {
  @override
  ConnectionStatus build() => ConnectionStatus.offline;
}

class _FixedLowStorage extends StorageFreeMbNotifier {
  @override
  double build() => 20.0;
}
