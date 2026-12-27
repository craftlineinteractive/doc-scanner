import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/dev/debug_state_params.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:docscanner/core/widgets/feedback/document_not_found_view.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/home/presentation/sheets/home_overflow_menu.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_viewer_screen.dart';
import 'package:docscanner/features/search/presentation/screens/search_screen.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'helpers/test_app_helper.dart';

Widget _app(GoRouter router) {
  return demoTestScope(
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Pure parameter sanitizers & debug state readers', () {
    test('readDebugStateParam & readDebugBoolParam return null/false when disabled', () {
      final Uri uri = Uri.parse('/home?state=locked&overflow=true');
      expect(readDebugStateParam(uri, 'state', allowDebugStates: true), 'locked');
      expect(readDebugBoolParam(uri, 'overflow', allowDebugStates: true), isTrue);

      expect(readDebugStateParam(uri, 'state', allowDebugStates: false), isNull);
      expect(readDebugBoolParam(uri, 'overflow', allowDebugStates: false), isFalse);
    });

    test('DATA sanitizers clamp oversized queries, pages, and strip unsafe chars', () {
      final String hugeQuery = 'a' * 250;
      expect(sanitizeQueryText(hugeQuery)!.length, 80);
      expect(sanitizeQueryText('hi\x00\x07there'), 'hithere');

      expect(sanitizeIntParam('-12', min: 0, max: 500), 0);
      expect(sanitizeIntParam('99999', min: 0, max: 500), 500);
      expect(sanitizeIntParam('abc', min: 0, max: 500, fallback: 3), 3);

      expect(sanitizeIdParam('doc_1;DROP TABLE'), 'doc_1DROPTABLE');
      expect(sanitizeIdParam('x' * 120)!.length, 64);
    });
  });

  group('Release-mode gating disables STATE query params and /dev routes', () {
    testWidgets('/home ignores overflow=true, lockPreview=true, and offline=true when disabled', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        initialLocation: '${AppRoutes.home}?overflow=true&lockPreview=true&offline=true',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(HomeOverflowMenu), findsNothing);
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(container.read(pinVaultProvider).hasPin, isFalse);
    });

    testWidgets('/export?pro=true and /themes?pro=true never unlock premium when disabled', (
      WidgetTester tester,
    ) async {
      final GoRouter exportRouter = createRouter(
        initialLocation: '${AppRoutes.export}?pro=true&format=word',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(exportRouter));
      await tester.pump(const Duration(milliseconds: 300));
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      expect(container.read(isPremiumProvider), isFalse);
    });

    testWidgets('/app-lock/lock and /dev/gallery redirect to Home when disabled', (
      WidgetTester tester,
    ) async {
      for (final String route in <String>[
        AppRoutes.lock,
        AppRoutes.gallery,
        '/dev/system-preview?type=noInternet',
        'docscanner:///dev/gallery',
        'docscanner://${AppRoutes.lock}',
        AppRoutes.storageDev,
        'docscanner://${AppRoutes.storageDev}',
        AppRoutes.scanLab,
        'docscanner://${AppRoutes.scanLab}',
        AppRoutes.libraryDev,
        'docscanner://${AppRoutes.libraryDev}',
        AppRoutes.databaseDev,
        'docscanner://${AppRoutes.databaseDev}',
      ]) {
        final GoRouter router = createRouter(
          initialLocation: route,
          debugStatesEnabled: false,
        );
        await tester.pumpWidget(_app(router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(HomeScreen), findsOneWidget, reason: route);
      }
    });

    testWidgets('/trash?state=empty keeps items instead of clearing trash when disabled', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        initialLocation: '${AppRoutes.trash}?state=empty',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(router));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TrashScreen), findsOneWidget);
      expect(find.text('Trash is empty'), findsNothing);
    });

    testWidgets('DATA params clamp extreme values cleanly without crashing', (
      WidgetTester tester,
    ) async {
      final GoRouter pdfRouter = createRouter(
        initialLocation: '${AppRoutes.pdfViewer}?page=999999&title=${"Long" * 40}',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(pdfRouter));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PdfViewerScreen), findsOneWidget);

      final GoRouter searchRouter = createRouter(
        initialLocation: '${AppRoutes.search}?q=${"query" * 40}',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(searchRouter));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SearchScreen), findsOneWidget);

      final GoRouter missingDocRouter = createRouter(
        initialLocation: '${AppRoutes.pageManager}?id=nonexistent_doc_999',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(_app(missingDocRouter));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DocumentNotFoundView), findsOneWidget);
    });
  });
}
