import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/constants/app_strings.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/cards/document_grid_card.dart';
import 'package:docscanner/core/widgets/cards/document_list_card.dart';
import 'package:docscanner/core/widgets/cards/folder_tile.dart';
import 'package:docscanner/core/widgets/feedback/empty_state.dart';
import 'package:docscanner/core/widgets/feedback/skeletons.dart';
import 'package:docscanner/core/widgets/inputs/app_search_field.dart';
import 'package:docscanner/core/widgets/navigation/app_top_bar.dart';
import 'package:docscanner/features/drawer/application/drawer_providers.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/guide/presentation/widgets/home_feature_card.dart';
import 'package:docscanner/features/home/presentation/widgets/home_folders_section.dart';
import 'package:docscanner/features/home/presentation/widgets/home_tools_row.dart';
import 'package:docscanner/features/search/presentation/screens/search_screen.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/system_states/application/system_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'helpers/test_app_helper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Home shows 3 folder tiles and 7 document cards with mock data', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(FolderTile), findsNWidgets(3));
    expect(find.text('Client Files'), findsOneWidget);
    expect(find.text('Property Docs'), findsOneWidget);
    expect(find.text('Personal IDs'), findsOneWidget);

    expect(find.byType(DocumentListCard), findsNWidgets(7));
    expect(find.text('Client_Ledger_2026'), findsOneWidget);
  });

  testWidgets('Home scan and add buttons are labelled for screen readers', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    for (final String label in <String>['Scan document', 'Add document']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    handle.dispose();
  });

  testWidgets('Tapping the plus half of DualPillFab opens Add Document sheet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    // Tap plus icon on DualPillFab
    await tester.tap(find.byIcon(Symbols.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Add Document'), findsOneWidget);
    expect(find.text('From Gallery'), findsOneWidget);
    expect(find.text('PDF as Image'), findsOneWidget);
    expect(find.text('Import Documents'), findsOneWidget);
  });

  testWidgets('View Mode toggle switches the list to a grid', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(DocumentListCard), findsNWidgets(7));
    expect(find.byType(DocumentGridCard), findsNothing);

    // Open overflow menu by targeting the top bar more button
    final Finder topBarMoreBtn = find.descendant(
      of: find.byType(AppTopBar),
      matching: find.byIcon(Symbols.more_horiz_rounded),
    );
    await tester.tap(topBarMoreBtn);
    await tester.pumpAndSettle();

    // Tap View Mode to toggle to Grid
    await tester.tap(find.text('View Mode'));
    await tester.pumpAndSettle();

    expect(find.byType(DocumentGridCard), findsNWidgets(7));
    expect(find.byType(DocumentListCard), findsNothing);
  });

  testWidgets('Drawer shows user name and sync status when signed in', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            drawer: const AppDrawer(),
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('alex.morgan@example.com'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);
  });

  testWidgets('Drawer shows Sign in with Google when signed out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          drawerUserProvider.overrideWith(SignedOutDrawerUserNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            drawer: const AppDrawer(),
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Back up your documents'), findsOneWidget);
    expect(find.text(AppStrings.signInWithGoogle), findsOneWidget);
  });

  testWidgets(
    'Empty Home always renders normal sections: Folders (0), New folder, Documents (0), nothing else',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        emptyTestScope(
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: createRouter(initialLocation: AppRoutes.home),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeFoldersSection), findsOneWidget);
      expect(find.text('Folders'), findsOneWidget);
      expect(find.byTooltip('New folder'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Scan your first document'), findsNothing);
      expect(find.text('Tap camera to scan'), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.text('On-device edge processing'), findsNothing);
      expect(find.byType(DocumentListCard), findsNothing);
      expect(find.byType(FolderTile), findsNothing);
    },
  );

  testWidgets(
    'Home has no inline AppSearchField and no avatar; Search icon opens SearchScreen and Back returns',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        demoTestScope(
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: createRouter(initialLocation: AppRoutes.home),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(AppSearchField), findsNothing);
      expect(find.byIcon(Symbols.person_rounded), findsNothing);
      expect(find.byTooltip('Search'), findsOneWidget);

      await tester.tap(find.byTooltip('Search'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SearchScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets('Home top bar at 360px width and 1.3x text scale has zero overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    FlutterErrorDetails? layoutError;
    final void Function(FlutterErrorDetails)? prevOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      layoutError = d;
      prevOnError?.call(d);
    };

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          textScaler: TextScaler.linear(1.3),
        ),
        child: demoTestScope(
          child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        ),
      ),
    );
    await tester.pump();
    FlutterError.onError = prevOnError;

    expect(layoutError, isNull);
    expect(find.byType(AppTopBar), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
  });

  testWidgets(
    'Empty Home New folder creates a folder and double-tap opens only one sheet',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        emptyTestScope(
          child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        ),
      );
      await tester.pump();

      // Rapid double-tap opens only one New Folder sheet.
      await tester.tap(find.byTooltip('New folder'));
      await tester.tap(find.byTooltip('New folder'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('New Folder'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Receipts 2026');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('New Folder'), findsNothing);
      expect(find.byType(FolderTile), findsOneWidget);
      expect(find.text('Receipts 2026'), findsOneWidget);
    },
  );

  testWidgets('one feature card; closed it leaves no gap and stays away', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeFeatureCard), findsOneWidget);
    final double before = tester.getTopLeft(find.byType(HomeToolsRow)).dy;
    final double card = tester.getTopLeft(find.byType(HomeFeatureCard)).dy;
    await tester.tap(
      find.descendant(
        of: find.byType(HomeFeatureCard),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeFeatureCard), findsNothing);
    expect(tester.getTopLeft(find.byType(HomeToolsRow)).dy, card);
    expect(before, greaterThan(card));
  });

  testWidgets('the import sheet has no footer and closes from the top', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(initialShowAddSheet: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add Document'), findsOneWidget);
    expect(find.textContaining('auto-cropping'), findsNothing);
    expect(find.text('Cancel'), findsNothing);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('Add Document'), findsNothing);
  });

  testWidgets('Home Tools Shortcut setting controls HomeToolsRow visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(HomeToolsRow), findsOneWidget);

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    container.read(settingsProvider.notifier).setToolsShortcut(false);
    await tester.pump();
    expect(find.byType(HomeToolsRow), findsNothing);

    container.read(settingsProvider.notifier).setToolsShortcut(true);
    await tester.pump();
    expect(find.byType(HomeToolsRow), findsOneWidget);
  });

  testWidgets('Home renders HomeSkeleton while loading is active', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    container.read(homeLoadingProvider.notifier).setLoading(true);
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(HomeSkeleton), findsOneWidget);
  });

  testWidgets(
    'Home renders 0 folders with documents and >0 folders with 0 documents cleanly',
    (WidgetTester tester) async {
      // >0 folders with 0 documents: empty library + create folder.
      await tester.pumpWidget(
        emptyTestScope(
          child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        ),
      );
      await tester.pump();

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      container.read(libraryStoreProvider.notifier).createFolder(
            name: 'Tax Folder',
            categoryColorKey: 'indigo',
            icon: Symbols.folder_rounded,
          );
      await tester.pump();

      expect(find.byType(FolderTile), findsOneWidget);

      container.read(settingsProvider.notifier).setRecentDocuments(false);
      await tester.pump();
      expect(find.text('Recent documents are hidden'), findsOneWidget);
    },
  );

  testWidgets('Home renders 0 folders with documents cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final List<String> folderIds = container
        .read(libraryStoreProvider)
        .folders
        .map((f) => f.id)
        .toList();
    for (final String id in folderIds) {
      container.read(libraryStoreProvider.notifier).deleteFolder(id);
    }
    await tester.pump();

    expect(find.byType(HomeFoldersSection), findsOneWidget);
    expect(find.byTooltip('New folder'), findsOneWidget);
    expect(find.byType(FolderTile), findsNothing);
    expect(find.byType(DocumentListCard), findsNWidgets(7));
  });
}
