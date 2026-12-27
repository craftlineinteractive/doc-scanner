import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/core/constants/app_config.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/buttons/primary_button.dart';
import 'package:docscanner/features/about/presentation/screens/about_screen.dart';
import 'package:docscanner/features/account/presentation/screens/account_screen.dart';
import 'package:docscanner/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:docscanner/features/drawer/application/drawer_providers.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/help/presentation/screens/help_screen.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/legal/presentation/screens/legal_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/storage/presentation/screens/storage_screen.dart';
import 'package:docscanner/features/support/presentation/screens/feedback_screen.dart';
import 'package:docscanner/features/system_states/application/system_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'helpers/test_app_helper.dart';

Widget _wrapRouter({
  required String initialLocation,
  List<dynamic> overrides = const <dynamic>[],
}) {
  return demoTestScope(
    overrides: overrides.cast(),
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: createRouter(initialLocation: initialLocation),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M19 Screen & Integration Tests', () {
    testWidgets(
      'HelpScreen searches, filters, expands, and Contact us opens Feedback',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapRouter(initialLocation: '/help'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Where are my scanned documents stored?'));
        await tester.pumpAndSettle();
        expect(find.textContaining('stored on this device'), findsOneWidget);

        await tester.tap(find.byTooltip('Search'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'zzzzunknown');
        await tester.pumpAndSettle();
        expect(find.text('No answers found'), findsOneWidget);

        await tester.tap(find.text('Contact us').first);
        await tester.pumpAndSettle();
        expect(find.byType(FeedbackScreen), findsOneWidget);
      },
    );

    testWidgets(
      'FeedbackScreen validates, expands diagnostics, and pops on send',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapRouter(initialLocation: '/feedback'));
        await tester.pumpAndSettle();

        final PrimaryButton sendBtn = tester.widget<PrimaryButton>(
          find.widgetWithText(PrimaryButton, 'Send feedback'),
        );
        expect(sendBtn.onPressed, isNull);
        expect(
          find.text('Tell us a bit more (at least 10 characters)'),
          findsOneWidget,
        );

        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -150),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text("What's included"));
        await tester.pumpAndSettle();
        expect(find.text('Device: Pixel 6 Pro'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).first,
          'Auto crop needs better contrast handling.',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Send feedback'));
        await tester.pumpAndSettle();
        expect(
          find.text('Opening your email app is coming later'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AboutScreen shows AppConfig version, Legal shows Draft notice, Licences opens LicensePage',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapRouter(initialLocation: '/about'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Version ${AppConfig.fallbackVersionName} (${AppConfig.fallbackBuildNumber})',
          ),
          findsOneWidget,
        );

        await tester.drag(
          find
              .descendant(
                of: find.byType(AboutScreen),
                matching: find.byType(ListView),
              )
              .first,
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open-source licences'));
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);

        await tester.pumpWidget(_wrapRouter(initialLocation: '/legal/privacy'));
        await tester.pumpAndSettle();
        expect(find.text('Draft notice'), findsOneWidget);
      },
    );

    testWidgets(
      'StorageScreen clears cache and shows low space banner when < 500 MB',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapRouter(
            initialLocation: '/storage',
            overrides: [
              storageFreeMbProvider.overrideWith(
                () => _TestFreeMbNotifier(320.0),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Your device is running low on space.'),
          findsOneWidget,
        );

        final Finder storageScrollable = find.descendant(
          of: find.byType(StorageScreen),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('Clear cache'),
          200,
          scrollable: storageScrollable.first,
        );
        await tester.tap(find.text('Clear cache'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();

        expect(find.text('Cache cleared'), findsOneWidget);
      },
    );

    testWidgets('Account: switch account, sign out keeps every document', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = createDemoContainer();
      addTearDown(container.dispose);
      container.read(drawerUserProvider.notifier).signIn();
      final int before = container.read(libraryStoreProvider).documents.length;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: createRouter(initialLocation: '/account'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Delete'), findsNothing);
      await tester.tap(find.text('Switch account'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AccountScreen), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(container.read(drawerUserProvider), isNull);
      expect(before, isPositive);
      expect(container.read(libraryStoreProvider).documents, hasLength(before));
    });

    testWidgets('Drawer and Settings entry points open M19 routes', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapRouter(initialLocation: '/home'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Symbols.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(AppDrawer), findsOneWidget);
      expect(
        find.text('${AppConfig.appName} v${AppConfig.fallbackVersionName}'),
        findsOneWidget,
      );

      final Finder drawerList = find.descendant(
        of: find.byType(AppDrawer),
        matching: find.byType(ListView),
      );
      await tester.drag(drawerList.first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Help & FAQ'));
      await tester.pumpAndSettle();
      expect(find.byType(HelpScreen), findsOneWidget);

      await tester.pumpWidget(_wrapRouter(initialLocation: '/settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      final Finder settingsList = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(ListView),
      );
      await tester.drag(settingsList.first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      await tester.drag(settingsList.first, const Offset(0, -1000));
      await tester.pumpAndSettle();
      // The section title and the row share this text; the row comes last.
      await tester.tap(find.text('Storage').last);
      await tester.pumpAndSettle();
      expect(find.byType(StorageScreen), findsOneWidget);

      await tester.pumpWidget(_wrapRouter(initialLocation: '/sign-in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Terms of Service'), findsOneWidget);
      await tester.pumpWidget(_wrapRouter(initialLocation: '/legal/terms'));
      await tester.pumpAndSettle();
      expect(find.byType(LegalScreen), findsOneWidget);
    });
  });
}

class _TestFreeMbNotifier extends StorageFreeMbNotifier {
  _TestFreeMbNotifier(this._value);
  final double _value;

  @override
  double build() => _value;
}
