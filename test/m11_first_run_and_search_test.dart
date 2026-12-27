import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/features/drawer/application/drawer_providers.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/onboarding/application/first_run_provider.dart';
import 'package:docscanner/dev/fixtures/demo_home_fixtures.dart';
import 'package:docscanner/features/onboarding/application/permissions_provider.dart';
import 'package:docscanner/features/search/domain/search_engine.dart';
import 'package:docscanner/features/search/domain/search_result.dart';
import 'package:docscanner/features/search/domain/search_scope.dart';
import 'package:docscanner/features/search/presentation/widgets/search_result_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'helpers/test_app_helper.dart';

Widget _routerApp({
  required ProviderContainer container,
  required GoRouter router,
}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M11 Pure Unit Tests: search()', () {
    final List<SearchIndexEntry> index = DemoSearchIndex.buildIndex();

    test('"invoice" returns 6 results (4 documents + 2 OCR text matches)', () {
      final SearchResponse res = search(
        index,
        const SearchQuery(text: 'invoice'),
      );

      expect(res.allCount, 6);
      expect(res.documentsCount, 4);
      expect(res.textMatchesCount, 2);
      expect(res.foldersCount, 0);
      expect(res.results.length, 6);
    });

    test('OCR off removes the 2 text matches for "invoice"', () {
      final SearchResponse res = search(
        index,
        const SearchQuery(text: 'invoice', includeOcrText: false),
      );

      expect(res.allCount, 4);
      expect(res.documentsCount, 4);
      expect(res.textMatchesCount, 0);
      expect(res.results.length, 4);
    });

    test('folder and date filters restrict matches accurately', () {
      final SearchResponse propertyOnly = search(
        index,
        const SearchQuery(text: 'invoice', folderId: 'folder_property_docs'),
      );
      expect(propertyOnly.results.length, 3);
      for (final SearchResult r in propertyOnly.results) {
        expect(r.folderId, 'folder_property_docs');
      }

      final SearchResponse clientOnly = search(
        index,
        const SearchQuery(text: 'invoice', folderId: 'folder_client_files'),
      );
      expect(clientOnly.results.length, 3);
      for (final SearchResult r in clientOnly.results) {
        expect(r.folderId, 'folder_client_files');
      }

      final SearchResponse todayOnly = search(
        index,
        const SearchQuery(text: 'invoice', date: SearchDateFilter.today),
        referenceDate: ScanDocument.mockToday,
      );
      expect(todayOnly.results.length, 1);
      expect(todayOnly.results.first.title, 'Invoice_Oct_Consulting');

      final SearchResponse last7Days = search(
        index,
        const SearchQuery(text: 'invoice', date: SearchDateFilter.last7Days),
        referenceDate: ScanDocument.mockToday,
      );
      expect(last7Days.results.length, 3);
    });

    test('nonsense query returns 0 results and sorting orders accurately', () {
      final SearchResponse emptyRes = search(
        index,
        const SearchQuery(text: 'xyzabc_no_match'),
      );
      expect(emptyRes.results, isEmpty);
      expect(emptyRes.allCount, 0);

      final SearchResponse byName = search(
        index,
        const SearchQuery(text: 'invoice', sort: SearchSort.nameAsc),
      );
      final List<String> titles = byName.results
          .map((SearchResult r) => r.title.toLowerCase())
          .toList();
      final List<String> sortedTitles = List<String>.from(titles)..sort();
      expect(titles, sortedTitles);

      final SearchResponse oldest = search(
        index,
        const SearchQuery(text: 'invoice', sort: SearchSort.oldest),
      );
      expect(
        oldest.results.first.modifiedAt.isBefore(
          oldest.results.last.modifiedAt,
        ),
        isTrue,
      );
    });
  });

  group('M11 Widget Tests: First-run flow & Search', () {
    testWidgets('Splash with auto=false does not auto-navigate', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      final GoRouter router = createRouter(
        initialLocation: '${AppRoutes.splash}?auto=false',
      );

      await tester.pumpWidget(_routerApp(container: container, router: router));
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('Doc Scanner'), findsOneWidget);
      expect(find.text('Scan. Enhance. Organize.'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
    });

    testWidgets(
      'Onboarding Continue advances pages 1->2->3 and page 3 hides Skip',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);
        final GoRouter router = createRouter(
          initialLocation: '${AppRoutes.onboarding}?page=1',
        );

        await tester.pumpWidget(
          _routerApp(container: container, router: router),
        );
        await tester.pumpAndSettle();

        expect(find.text('Scan Anything Instantly'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Enhance and Organize'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Backup to Your Own Google Drive'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.text('Skip'), findsNothing);
      },
    );

    testWidgets(
      'Onboarding Skip marks onboardingDone and navigates to permissions',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);
        final GoRouter router = createRouter(
          initialLocation: '${AppRoutes.onboarding}?page=1',
        );

        await tester.pumpWidget(
          _routerApp(container: container, router: router),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(container.read(firstRunProvider).onboardingDone, isTrue);
        expect(find.text('Allow Access to Get Started'), findsOneWidget);
      },
    );

    testWidgets(
      'Permissions Allow Access grants chips; Not now skips; Denied shows Open Settings',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);
        final GoRouter router = createRouter(
          initialLocation: '${AppRoutes.permissions}?state=default',
        );

        await tester.pumpWidget(
          _routerApp(container: container, router: router),
        );
        await tester.pumpAndSettle();

        expect(find.text('Required'), findsOneWidget);
        expect(find.text('Optional'), findsOneWidget);

        await tester.tap(find.text('Allow Access'));
        await tester.pump();
        expect(find.text('Allowed'), findsNWidgets(2));
        expect(
          container.read(permissionsProvider).camera,
          PermissionStatus.granted,
        );

        // Pump past normal delay to arrive at Sign-In
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Continue with Google'), findsOneWidget);

        // Test Not now directly without changing reset permissions
        final ProviderContainer c2 = ProviderContainer();
        addTearDown(c2.dispose);
        final GoRouter r2 = createRouter(
          initialLocation: '${AppRoutes.permissions}?state=default',
        );
        await tester.pumpWidget(_routerApp(container: c2, router: r2));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(c2.read(permissionsProvider).camera, PermissionStatus.notAsked);
        expect(find.text('Continue with Google'), findsOneWidget);

        // Test Denied gallery state
        final ProviderContainer c3 = ProviderContainer();
        addTearDown(c3.dispose);
        final GoRouter r3 = createRouter(
          initialLocation: '${AppRoutes.permissions}?state=denied',
        );
        await tester.pumpWidget(_routerApp(container: c3, router: r3));
        await tester.pumpAndSettle();
        expect(find.text('Denied'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);
      },
    );

    testWidgets(
      'Sign-In Continue shows Signing in..., signs in & goes Home; Skip goes signed out; error shows Try again',
      (WidgetTester tester) async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);
        final GoRouter router = createRouter(
          initialLocation: '${AppRoutes.signIn}?state=idle',
        );

        await tester.pumpWidget(
          _routerApp(container: container, router: router),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue with Google'));
        await tester.pump();
        expect(find.text('Signing in...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        expect(container.read(drawerUserProvider), isNotNull);
        expect(container.read(firstRunProvider).signInHandled, isTrue);
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);

        // Skip for now -> signed out at Home
        final ProviderContainer c2 = ProviderContainer();
        addTearDown(c2.dispose);
        final GoRouter r2 = createRouter(
          initialLocation: '${AppRoutes.signIn}?state=idle',
        );
        await tester.pumpWidget(_routerApp(container: c2, router: r2));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip for now'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(c2.read(drawerUserProvider), isNull);
        expect(find.byType(HomeScreen), findsOneWidget);

        // Error state -> Try again
        final ProviderContainer c3 = ProviderContainer();
        addTearDown(c3.dispose);
        final GoRouter r3 = createRouter(
          initialLocation: '${AppRoutes.signIn}?state=error',
        );
        await tester.pumpWidget(_routerApp(container: c3, router: r3));
        await tester.pumpAndSettle();
        expect(find.text('Try again'), findsOneWidget);
        expect(
          find.text('Sign-in failed. Check your connection and try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Search typing "invoice", Documents chip filter, xyzabc no-results + Clear search, and Home search entry',
      (WidgetTester tester) async {
        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);
        final GoRouter router = createRouter(initialLocation: AppRoutes.home);

        await tester.pumpWidget(
          _routerApp(container: container, router: router),
        );
        await tester.pumpAndSettle();

        // Tap Home top bar search icon to navigate to /search
        await tester.tap(find.byTooltip('Search'));
        await tester.pumpAndSettle();
        expect(find.text('Recent searches'), findsOneWidget);

        // Type "invoice" and wait for debounce
        await tester.enterText(find.byType(TextField), 'invoice');
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.text('6 results'), findsOneWidget);
        expect(find.byType(SearchResultCard), findsAtLeastNWidgets(5));

        // Tap Documents 4 chip
        await tester.tap(find.text('Documents 4'));
        await tester.pumpAndSettle();
        expect(find.text('4 results'), findsOneWidget);
        expect(find.byType(SearchResultCard), findsNWidgets(4));

        // Reset chip back to All and search "xyzabc"
        await tester.tap(find.text('All 6'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'xyzabc');
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        expect(find.text('No results found'), findsOneWidget);
        await tester.tap(find.text('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Recent searches'), findsOneWidget);
      },
    );

    testWidgets(
      '360x640 compact screen with 1.3 textScale and keyboard open renders cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        final List<String> locations = <String>[
          '${AppRoutes.onboarding}?page=1',
          '${AppRoutes.permissions}?state=denied',
          '${AppRoutes.signIn}?state=error',
          '${AppRoutes.search}?state=results&q=invoice',
        ];

        for (final String loc in locations) {
          final ProviderContainer container = createDemoContainer();
          addTearDown(container.dispose);
          final GoRouter router = createRouter(initialLocation: loc);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.3),
                viewInsets: EdgeInsets.only(bottom: 260),
              ),
              child: _routerApp(container: container, router: router),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: 'Failed on $loc');
        }
      },
    );
  });
}
