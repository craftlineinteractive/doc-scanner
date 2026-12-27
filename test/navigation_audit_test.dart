import 'dart:io';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/route_registry.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/dialogs/low_storage_dialog.dart';
import 'package:docscanner/features/app_lock/presentation/screens/app_lock_settings_screen.dart';
import 'package:docscanner/features/backup/presentation/screens/backup_sync_screen.dart';
import 'package:docscanner/features/home/presentation/sheets/home_overflow_menu.dart';
import 'package:docscanner/features/library/presentation/screens/favourites_screen.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/import_export/presentation/screens/document_import_export_screen.dart';
import 'package:docscanner/features/local_backup/presentation/screens/local_backup_screen.dart';
import 'package:docscanner/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:docscanner/features/onboarding/presentation/screens/permissions_screen.dart';
import 'package:docscanner/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:docscanner/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart';
import 'package:docscanner/features/qr/presentation/screens/qr_generator_screen.dart';
import 'package:docscanner/features/search/presentation/screens/search_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/storage/presentation/screens/storage_screen.dart';
import 'package:docscanner/features/tags/presentation/screens/manage_tags_screen.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'helpers/test_app_helper.dart';

Widget _appFor(GoRouter router) {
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

  group('Static navigation audit', () {
    test('every AppRoutes constant is registered in route_registry and router', () {
      final String routesSrc = File('lib/app/routes.dart').readAsStringSync();
      final String routerSrc = <String>[
        File('lib/app/app_router.dart').readAsStringSync(),
        File('lib/app/m19_routes.dart').readAsStringSync(),
        File('lib/app/m20_routes.dart').readAsStringSync(),
      ].join('\n');

      final RegExp constPattern = RegExp(
        r"static const String (\w+)\s*=\s*'([^']+)';",
      );
      final Map<String, String> constants = <String, String>{
        for (final RegExpMatch m in constPattern.allMatches(routesSrc))
          m.group(1)!: m.group(2)!,
      };

      expect(kAllAppRoutes.length, constants.length);
      for (final AppRouteSpec spec in kAllAppRoutes) {
        expect(constants[spec.name], spec.path, reason: spec.name);
        expect(
          RegExp('path:\\s*AppRoutes\\.${spec.name}\\b').hasMatch(routerSrc),
          isTrue,
          reason: 'Missing GoRoute for AppRoutes.${spec.name}',
        );
      }

      final String liveCode = <String>[
        ...Directory('lib/features')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))
            .map((File f) => f.readAsStringSync()),
        ...Directory('lib/core')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))
            .map((File f) => f.readAsStringSync()),
      ].join('\n');

      for (final AppRouteSpec spec in kAllAppRoutes) {
        if (spec.kind != AppRouteKind.screen) continue;
        final RegExp refPattern = spec.name == 'folderDetail'
            ? RegExp(r'AppRoutes\.(?:folderDetail|folderDetailPath)\b')
            : RegExp('AppRoutes\\.${spec.name}\\b');
        final int refs = refPattern.allMatches(liveCode).length +
            (spec.name == 'splash' ? 1 : 0);
        expect(
          refs,
          greaterThan(0),
          reason: 'Screen route AppRoutes.${spec.name} has zero entry points',
        );
      }
    });
  });

  group('Runtime navigation reachability & first-run flow', () {
    testWidgets('First-run Splash -> Onboarding -> Permissions -> SignIn ends at /home with clear stack', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.splash);
      await tester.pumpWidget(_appFor(router));
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(OnboardingScreen), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PermissionsScreen), findsOneWidget);

      await tester.tap(find.text('Not now'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SignInScreen), findsOneWidget);

      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();
      expect(find.text('Start like a Pro'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('Home reaches Search, Settings sub-screens, and Drawer screens', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_appFor(router));
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Search'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SearchScreen), findsOneWidget);
      router.pop();
      await tester.pump(const Duration(milliseconds: 300));

      router.push(AppRoutes.settings);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SettingsScreen), findsOneWidget);

      Future<void> tapTile(String label) async {
        for (int i = 0; i < 8 && find.text(label).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -250));
          await tester.pump();
        }
        // A section title can share the row's text; the row comes last.
        await tester.ensureVisible(find.text(label).last);
        await tester.pump();
        await tester.tap(find.text(label).last);
      }

      await tapTile('Auto Local Backup and Restore');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(LocalBackupScreen), findsOneWidget);
      router.pop();
      await tester.pump(const Duration(milliseconds: 300));

      await tapTile('Document Import and Export');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DocumentImportExportScreen), findsOneWidget);
      router.pop();
      await tester.pump(const Duration(milliseconds: 300));

      await tapTile('Protect Document');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AppLockSettingsScreen), findsOneWidget);
      router.pop();
      await tester.pump(const Duration(milliseconds: 300));

      await tapTile('Storage');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(StorageScreen), findsOneWidget);
      router.go(AppRoutes.home);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify drawer entry destinations instantiate cleanly via router.
      for (final ({String route, Type screen}) check in <({String route, Type screen})>[
        (route: AppRoutes.favourites, screen: FavouritesScreen),
        (route: AppRoutes.manageTags, screen: ManageTagsScreen),
        (route: AppRoutes.trash, screen: TrashScreen),
        (route: AppRoutes.pdfToolsHub, screen: PdfToolsHubScreen),
        (route: AppRoutes.qrGenerator, screen: QrGeneratorScreen),
      ]) {
        router.push(check.route);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(check.screen), findsOneWidget);
        router.pop();
        await tester.pump(const Duration(milliseconds: 200));
      }
    });

    testWidgets('HomeOverflowMenu Sync Now opens BackupSyncScreen and LowStorageDialog Manage storage opens StorageScreen', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_appFor(router));
      await tester.pump();

      HomeOverflowMenu.show(context: tester.element(find.byType(HomeScreen)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Sync Now'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(BackupSyncScreen), findsOneWidget);
      router.pop();
      await tester.pump(const Duration(milliseconds: 300));

      LowStorageDialog.show(
        tester.element(find.byType(HomeScreen)),
        shortfall: 25.0,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Manage storage'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(StorageScreen), findsOneWidget);
    });
  });
}
