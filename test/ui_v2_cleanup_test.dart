import 'dart:io';

import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/inputs/app_search_field.dart';
import 'package:docscanner/core/widgets/navigation/app_top_bar.dart';
import 'package:docscanner/core/widgets/navigation/expandable_search_title_bar.dart';
import 'package:docscanner/features/account/presentation/screens/account_screen.dart';
import 'package:docscanner/features/backup/presentation/widgets/backup_account_and_settings.dart';
import 'package:docscanner/features/drawer/domain/drawer_user.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/help/presentation/screens/help_screen.dart';
import 'package:docscanner/features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/app_language_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'helpers/test_app_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('UI v2 static code checks', () {
    test('lib/ has no removed AppTopBar avatar params or Home search wiring', () {
      final Directory libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final RegExp removedParamsRe = RegExp(r'\b(showAvatar|onAvatarTap)\b');
      final RegExp appTopBarCallRe = RegExp(
        r'AppTopBar\s*\(([\s\S]*?)\)',
        multiLine: true,
      );

      final List<File> dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.dart'))
          .toList();

      for (final File file in dartFiles) {
        final String path = file.path.replaceAll('\\', '/');
        final String src = file.readAsStringSync();

        expect(
          removedParamsRe.hasMatch(src),
          isFalse,
          reason: '$path still references showAvatar or onAvatarTap',
        );

        for (final RegExpMatch m in appTopBarCallRe.allMatches(src)) {
          expect(
            m.group(0)!.contains('avatarUrl'),
            isFalse,
            reason: '$path passes removed avatarUrl to AppTopBar',
          );
        }
      }

      final String appTopBarSrc = File(
        'lib/core/widgets/navigation/app_top_bar.dart',
      ).readAsStringSync();
      expect(appTopBarSrc.contains('avatarUrl'), isFalse);
      expect(appTopBarSrc.contains('Symbols.person'), isFalse);

      final String homeScreenSrc = File(
        'lib/features/home/presentation/screens/home_screen.dart',
      ).readAsStringSync();
      expect(homeScreenSrc.contains('AppSearchField'), isFalse);
      expect(homeScreenSrc.contains('searchDocsHint'), isFalse);
      expect(homeScreenSrc.contains('EmptyState'), isFalse);
      expect(homeScreenSrc.contains('On-device edge processing'), isFalse);
    });
  });

  group('UI v2 chrome vs content avatars', () {
    testWidgets('AppTopBar renders no user avatar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            appBar: AppTopBar(
              onMenuTap: () {},
              onProTap: () {},
              onSearchTap: () {},
              onMoreTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Menu'), findsOneWidget);
      expect(find.byTooltip('Search'), findsOneWidget);
      expect(find.byTooltip('More options'), findsOneWidget);
      expect(find.byType(CircleAvatar), findsNothing);
      expect(find.byIcon(Symbols.person_rounded), findsNothing);
    });

    testWidgets(
      'Content avatars remain in Drawer, AccountScreen, and BackupAccountCard',
      (WidgetTester tester) async {
        // Signed-in drawer keeps avatar.
        await tester.pumpWidget(
          demoTestScope(
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: AppDrawer()),
            ),
          ),
        );
        await tester.pump();
        expect(find.byIcon(Symbols.person_rounded), findsAtLeastNWidgets(1));

        // Account screen keeps user avatar.
        await tester.pumpWidget(
          demoTestScope(
            child: MaterialApp(
              theme: AppTheme.light,
              home: const AccountScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(CircleAvatar), findsAtLeastNWidgets(1));

        // Backup account card keeps user avatar.
        const DrawerUser user = DrawerUser.mockUser;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: BackupAccountCard(user: user, onChangeAccountTap: () {}),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(CircleAvatar), findsOneWidget);
      },
    );
  });

  group('ExpandableSearchTitleBar & page filter routes', () {
    testWidgets('ExpandableSearchTitleBar expands, searches, and clears', (
      WidgetTester tester,
    ) async {
      String lastQuery = 'uncalled';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                ExpandableSearchTitleBar(
                  title: 'Test Page',
                  hintText: 'Filter items',
                  onQueryChanged: (String q) => lastQuery = q,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Test Page'), findsOneWidget);
      expect(find.byType(AppSearchField), findsNothing);

      await tester.tap(find.byTooltip('Search'));
      await tester.pump();
      expect(find.text('Test Page'), findsOneWidget);
      expect(find.byType(AppSearchField), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'receipt');
      await tester.pump();
      expect(lastQuery, 'receipt');

      await tester.tap(find.byTooltip('Close search'));
      await tester.pump();
      expect(find.byType(AppSearchField), findsNothing);
      expect(lastQuery, '');
    });

    testWidgets(
      'Help, PDF Tools Hub, and App Language open with search pre-expanded when ?q= is set',
      (WidgetTester tester) async {
        final List<({String route, Type screen, Type barCheck, String expectText})>
        cases =
            <({String route, Type screen, Type barCheck, String expectText})>[
              (
                route: '/help?q=backup',
                screen: HelpScreen,
                barCheck: ExpandableSearchTitleBar,
                expectText: 'backup',
              ),
              (
                route: '/pdf-tools?q=merge',
                screen: PdfToolsHubScreen,
                barCheck: ExpandableSearchTitleBar,
                expectText: 'Merge Files',
              ),
              (
                route: '/settings/language?q=Hindi',
                screen: AppLanguageScreen,
                barCheck: ExpandableSearchTitleBar,
                expectText: 'Hindi',
              ),
            ];

        for (final c in cases) {
          final GoRouter router = createRouter(initialLocation: c.route);
          await tester.pumpWidget(
            demoTestScope(
              child: MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          expect(find.byType(c.screen), findsOneWidget);
          expect(find.byType(c.barCheck), findsOneWidget);
          expect(
            find.byType(AppSearchField),
            findsOneWidget,
            reason: '${c.route} should pre-expand AppSearchField',
          );
          expect(find.textContaining(c.expectText), findsAtLeastNWidgets(1));
        }
      },
    );

    testWidgets('OcrLanguageManagerScreen keeps ExpandableSearchTitleBar parity', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        demoTestScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OcrLanguageManagerScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ExpandableSearchTitleBar), findsOneWidget);
      expect(find.byType(AppSearchField), findsNothing);
      await tester.tap(find.byTooltip('Search'));
      await tester.pump();
      expect(find.byType(AppSearchField), findsOneWidget);
    });
  });
}
