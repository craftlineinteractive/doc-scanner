import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/route_registry.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/feedback/document_not_found_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'helpers/test_app_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Empty App Smoke Test (Fresh Install without Demo Fixtures)', () {
    testWidgets('all reachable user routes render cleanly with zero fixtures in light & dark', (
      WidgetTester tester,
    ) async {
      final List<String> routes = <String>[
        for (final AppRouteSpec spec in kAllAppRoutes)
          if (spec.kind != AppRouteKind.devPreview &&
              spec.path != AppRoutes.lock &&
              spec.path != AppRoutes.splash)
            spec.path == AppRoutes.folderDetail
                ? AppRoutes.folderDetailPath('missing_folder')
                : spec.path,
      ];

      for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
        for (final String route in routes) {
          FlutterErrorDetails? caught;
          final void Function(FlutterErrorDetails)? prevOnError =
              FlutterError.onError;
          FlutterError.onError = (FlutterErrorDetails d) {
            caught = d;
            prevOnError?.call(d);
          };

          final GoRouter router = createRouter(
            initialLocation: route,
            debugStatesEnabled: false,
          );
          await tester.pumpWidget(
            buildEmptyRouterApp(
              router,
              theme: mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 250));

          final dynamic ex = tester.takeException();
          FlutterError.onError = prevOnError;

          expect(ex, isNull, reason: 'Exception on empty route $route ($mode)');
          expect(
            caught,
            isNull,
            reason: 'FlutterError on empty route $route ($mode): ${caught?.summary}',
          );
        }
      }
    });

    testWidgets('document viewer id routes render DocumentNotFoundView without fixtures', (
      WidgetTester tester,
    ) async {
      for (final String route in <String>[
        AppRoutes.postScanViewer,
        AppRoutes.savedViewer,
        AppRoutes.pageManager,
        '${AppRoutes.savedViewer}?id=nonexistent_doc',
      ]) {
        final GoRouter router = createRouter(
          initialLocation: route,
          debugStatesEnabled: false,
        );
        await tester.pumpWidget(buildEmptyRouterApp(router));
        await tester.pump(const Duration(milliseconds: 150));

        expect(
          find.byType(DocumentNotFoundView),
          findsOneWidget,
          reason: 'Expected DocumentNotFoundView on empty app route $route',
        );
      }

      // Folder detail with no folders shows safe not-found state
      final GoRouter folderRouter = createRouter(
        initialLocation: AppRoutes.folderDetailPath('missing_folder'),
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(buildEmptyRouterApp(folderRouter));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Folder not found'), findsOneWidget);
    });
  });
}
