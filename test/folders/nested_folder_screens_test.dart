import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/theme/doc_colors.dart';
import 'package:docscanner/core/theme/folder_style_tokens.dart';
import 'package:docscanner/core/widgets/navigation/folder_path_bar.dart';
import 'package:docscanner/features/folders/presentation/dialogs/own_color_dialog.dart';
import 'package:docscanner/features/folders/presentation/folder_path_navigation.dart';
import 'package:docscanner/features/folders/presentation/screens/folder_detail_screen.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/home/presentation/sheets/add_document_sheet.dart';
import 'package:docscanner/features/search/application/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../helpers/test_app_helper.dart';

late ProviderContainer _c;
late GoRouter _router;

LibraryStoreNotifier get _store => _c.read(libraryStoreProvider.notifier);
LibraryState get _library => _c.read(libraryStoreProvider);

String _make(String name, [String? parentId]) => _store
    .createFolder(
      name: name,
      categoryColorKey: 'indigo',
      icon: Symbols.folder_rounded,
      parentId: parentId,
    )
    .id;

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double text = 1,
  ThemeData? theme,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  _c = createEmptyContainer();
  addTearDown(_c.dispose);
  _router = createRouter(initialLocation: AppRoutes.home);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: _c,
      child: MaterialApp.router(
        theme: theme ?? AppTheme.light,
        routerConfig: _router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps [text] on the screen in front.
Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

String _title(WidgetTester tester) => _library
    .folderById(
      tester
          .widget<FolderDetailScreen>(find.byType(FolderDetailScreen).last)
          .folderId,
    )!
    .name;

void main() {
  testWidgets('three levels: made by hand, path, Back, import target', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    _make('Work');
    await tester.pumpAndSettle();
    await _tap(tester, 'Work');
    for (final String name in <String>['Bills', '2026']) {
      await tester.tap(find.byTooltip('New folder').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      await _tap(tester, 'Create');
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await _tap(tester, name);
    }
    expect(_title(tester), '2026');
    final String deepest = _library.folders.last.id;
    expect(_library.folderPathLabel(deepest), 'Work › Bills › 2026');
    final FolderPathBar bar = tester.widget(find.byType(FolderPathBar).last);
    expect(
      <String>[for (final FolderPathStep s in bar.steps) s.label],
      <String>['Home', 'Work', 'Bills', '2026'],
    );
    await _tap(tester, 'Import');
    expect(
      tester.widget<AddDocumentSheet>(find.byType(AddDocumentSheet)).folderId,
      deepest,
    );
    await _back(tester);

    bar.steps[1].onTap!();
    await tester.pumpAndSettle();
    expect(_title(tester), 'Work');
    await _back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    // Only the one at the top is on Home.
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Bills'), findsNothing);
  });

  testWidgets('a scan saved in a folder: Back walks up from it', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    final String work = _make('Work');
    final String bills = _make('Bills', work);
    _router.go(AppRoutes.reviewScan);
    await tester.pumpAndSettle();
    openOnFolderPath(
      _router,
      _library,
      folderId: bills,
      location: AppRoutes.favourites,
    );
    await tester.pumpAndSettle();
    expect(find.byType(FolderDetailScreen), findsNothing);
    await _back(tester);
    expect(_title(tester), 'Bills');
    await _back(tester);
    expect(_title(tester), 'Work');
    await _back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('move: not into itself, a taken name is told', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    final String work = _make('Work');
    final String bills = _make('Bills', work);
    _make('2026', bills);
    final String other = _make('Other');
    _make('Bills', other);
    _router.push(AppRoutes.folderDetailPath(bills));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Folder options'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Move folder');
    expect(find.text("Move 'Bills'"), findsOneWidget);
    // Its own folder is on the page behind, not among the places to choose.
    expect(find.text('2026').hitTestable(), findsNothing);
    await _tap(tester, 'Other');
    await _tap(tester, 'Move');
    expect(_library.folderById(bills)!.parentId, work);
    expect(
      find.text('There is already a folder with this name'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Move');
    expect(_library.folderById(bills)!.parentId, isNull);
    await _tap(tester, 'Undo');
    expect(_library.folderById(bills)!.parentId, work);
  });

  testWidgets('deleting tells what goes, search finds it deep down', (
    WidgetTester tester,
  ) async {
    await _open(tester);
    final String work = _make('Work');
    final String bills = _make('Bills', work);
    _make('Invoices', bills);
    _c.read(searchProvider.notifier)
      ..setFolderFilter(work)
      ..setTextImmediate('invoi');
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      _c.read(searchProvider).response.results.single.folderName,
      'Work › Bills',
    );
    _router.push(AppRoutes.folderDetailPath(work));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Folder options'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Delete folder');
    expect(find.textContaining('2 folders will be moved'), findsOneWidget);
    await _tap(tester, 'Delete');
    expect(_library.folders, isEmpty);
    _store.undoLastAction();
    expect(_library.folders, hasLength(3));
  });

  for (final (Size size, double text, bool isDark)
      in const <(Size, double, bool)>[
        (Size(320, 568), 2, true),
        (Size(412, 915), 1, false),
      ]) {
    testWidgets('folder look at $size x$text: rows and own color', (
      WidgetTester tester,
    ) async {
      final ThemeData theme = isDark ? AppTheme.dark : AppTheme.light;
      await _open(tester, theme: theme);
      _store.createFolder(
        name: 'Old',
        categoryColorKey: 'brown',
        icon: Symbols.inventory_2_rounded,
      );
      tester.view.physicalSize = size;
      _router.push(AppRoutes.folderDetailPath(_library.folders.single.id));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Folder options'));
      await tester.pumpAndSettle();
      tester.platformDispatcher.textScaleFactorTestValue = text;
      await _tap(tester, 'Change color and icon');
      // The last icon and the last color are in view at once.
      for (final String chosen in <String>['icon Archive', 'color Brown']) {
        await tester.ensureVisible(find.bySemanticsLabel('Folder $chosen'));
        await tester.pumpAndSettle();
        final Rect at = tester.getRect(
          find.bySemanticsLabel('Folder $chosen'),
        );
        expect(at.left >= 0 && at.right <= size.width, isTrue, reason: chosen);
      }
      await tester.ensureVisible(
        find.bySemanticsLabel('Choose your own color'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Choose your own color'));
      await tester.pumpAndSettle();
      expect(find.byType(OwnColorDialog), findsOneWidget);
      final Finder code = find.descendant(
        of: find.byType(OwnColorDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(code, '12');
      await tester.pump();
      expect(find.text('Six digits, 0–9 and A–F'), findsOneWidget);
      await tester.enterText(code, '#FFFF00');
      await tester.pump();
      await _tap(tester, 'Use color');
      expect(
        find.bySemanticsLabel('Own color #FFFF00, change'),
        findsOneWidget,
      );
      await _tap(tester, 'Save');
      final ScanFolder saved = _library.folders.single;
      expect(saved.categoryColorKey, 'own_ffff00');
      expect(saved.icon, Symbols.inventory_2_rounded);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  }

  test('every color, also an extreme one, keeps the icon readable', () {
    for (final DocColors colors in <DocColors>[
      DocColors.light,
      DocColors.dark,
    ]) {
      for (final String key in <String>[
        ...FolderStyleTokens.colorKeys.skip(8),
        for (final int c in <int>[0, 0xFFFFFF, 0xFFFF00, 0x0000FF, 0x808080])
          FolderStyleTokens.keyForOwnColor(Color(0xFF000000 | c)),
      ]) {
        final (Color accent, Color tint) = FolderStyleTokens.resolveColors(
          key,
          colors,
        );
        expect(
          FolderStyleTokens.contrast(accent, tint),
          greaterThanOrEqualTo(4.5),
          reason: key,
        );
      }
    }
  });

  test('icons and colors have keys that are read back', () {
    final Set<String> keys = <String>{};
    for (final FolderIconOption o in FolderStyleTokens.icons) {
      expect(keys.add(o.key), isTrue);
      expect(FolderStyleTokens.iconForKey(o.key), o.icon);
      expect(FolderStyleTokens.keyForIcon(o.icon), o.key);
    }
    expect(FolderStyleTokens.iconForKey('gone'), Symbols.folder_rounded);
    const Color mixed = Color(0xFF3F8A2B);
    final String key = FolderStyleTokens.keyForOwnColor(mixed);
    expect(FolderStyleTokens.ownColorOf(key), mixed);
    expect(FolderStyleTokens.ownColorOf('own_zz'), isNull);
  });
}
