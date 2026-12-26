import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/utils/name_validator.dart';
import 'package:docscanner/core/widgets/cards/document_list_card.dart';
import 'package:docscanner/core/widgets/cards/folder_tile.dart';
import 'package:docscanner/dev/fixtures/demo_home_fixtures.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/application/selection_provider.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'helpers/test_app_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M12 Pure Unit Tests', () {
    test('NameValidator rejects empty, whitespace, >40 chars, forbidden, duplicates', () {
      expect(NameValidator.validateFolderName('').errorMessage, 'Enter a name');
      expect(
        NameValidator.validateFolderName('   ').errorMessage,
        'Enter a name',
      );
      expect(
        NameValidator.validateFolderName('a' * 41).errorMessage,
        'Name is too long (max 40 characters)',
      );
      for (final String bad in <String>[
        'a/b',
        r'a\b',
        'a:b',
        'a*b',
        'a?b',
        'a"b',
        'a<b',
        'a>b',
        'a|b',
      ]) {
        expect(
          NameValidator.validateFolderName(bad).errorMessage,
          'Name can\'t contain / \\ : * ? " < > |',
        );
      }
      expect(
        NameValidator.validateFolderName(
          'client files',
          existingNames: const <String>['Client Files'],
        ).errorMessage,
        'A folder with this name already exists',
      );
      expect(
        NameValidator.validateDocumentName(
          'rent_agreement_2026',
          existingNames: const <String>['Rent_Agreement_2026'],
        ).errorMessage,
        'A document with this name already exists in this folder',
      );

      final NameValidationResult valid = NameValidator.validateFolderName(
        '  Taxes 2026  ',
        existingNames: const <String>['Client Files'],
      );
      expect(valid.isValid, isTrue);
      expect(valid.trimmed, 'Taxes 2026');
    });

    test('SortOption comparators sort by all 6 modes correctly', () {
      final List<ScanDocument> docs = const DemoHomeRepository().documents();
      final byDateNewest = sortDocuments(docs, SortOption.dateNewest);
      expect(byDateNewest.first.id, 'doc_1');
      expect(byDateNewest.last.id, 'doc_7');

      final byDateOldest = sortDocuments(docs, SortOption.dateOldest);
      expect(byDateOldest.first.id, 'doc_7');

      final byNameAsc = sortDocuments(docs, SortOption.nameAsc);
      expect(byNameAsc.first.title, 'Archive_Contract_2026');

      final byNameDesc = sortDocuments(docs, SortOption.nameDesc);
      expect(byNameDesc.first.title, 'Vendor_Invoice_2026');

      final bySize = sortDocuments(docs, SortOption.sizeLargest);
      expect(bySize.first.id, 'doc_3'); // 8.5 MB

      final byPages = sortDocuments(docs, SortOption.pagesMost);
      expect(byPages.first.id, 'doc_3'); // 39 pages
    });
  });

  group('M12 Widget Tests', () {
    Future<ProviderContainer> pumpApp(
      WidgetTester tester, {
      String initialLocation = AppRoutes.home,
    }) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createRouter(initialLocation: initialLocation);
      final container = createDemoContainer(
        overrides: [routerProvider.overrideWithValue(router)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DocScannerApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      return container;
    }

    testWidgets('Create folder validates duplicate and adds tile to Home', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('New folder'));
      await tester.pumpAndSettle();

      // Initially disabled
      final ElevatedButton createBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Create'),
      );
      expect(createBtn.onPressed, isNull);

      // Duplicate shows helper error
      await tester.enterText(find.byType(TextField).last, 'client files');
      await tester.pump();
      expect(find.text('A folder with this name already exists'), findsOneWidget);

      // Valid name enables Create, creates folder, shows snackbar
      await tester.enterText(find.byType(TextField).last, 'Taxes 2026');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
      await tester.pumpAndSettle();

      expect(find.text('Folder created'), findsOneWidget);
      expect(find.text('Taxes 2026'), findsOneWidget);
      expect(find.byType(FolderTile), findsNWidgets(4));
    });

    testWidgets(
      'Folder detail shows 4 docs, supports empty, rename, and delete to Trash',
      (WidgetTester tester) async {
        final container = await pumpApp(tester);
        // Open Client Files
        await tester.tap(find.text('Client Files'));
        await tester.pumpAndSettle();

        expect(find.text('4 items'), findsOneWidget);
        expect(find.byType(DocumentListCard), findsNWidgets(4));

        // Rename Client Files via FolderOptionsSheet
        await tester.tap(find.byTooltip('Folder options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'VIP Clients');
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        // Title and folder path.
        expect(find.text('VIP Clients'), findsNWidgets(2));

        // Delete folder moves its 4 docs to Trash & pops to Home
        await tester.tap(find.byTooltip('Folder options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete folder'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            '4 documents will be moved to Trash. This can be undone for 30 days.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(find.text("Deleted 'VIP Clients'"), findsOneWidget);
        expect(
          container.read(trashProvider).items.any((t) => t.title == 'VIP Clients'),
          isTrue,
        );
      },
    );

    testWidgets('Empty folder shows empty state', (WidgetTester tester) async {
      final container = await pumpApp(tester);
      final created = container
          .read(libraryStoreProvider.notifier)
          .createFolder(
            name: 'Fresh Folder',
            categoryColorKey: 'sky',
            icon: Icons.folder,
          );
      await tester.pump();
      await tester.tap(find.text('Fresh Folder'));
      await tester.pumpAndSettle();

      expect(find.text('This folder is empty'), findsOneWidget);
      expect(find.text('Scan or import documents into ${created.name}'), findsOneWidget);
    });

    testWidgets('Sort updates Home order and chip label', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Name A to Z'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Name'), findsOneWidget);
      final firstCard = tester.widget<DocumentListCard>(
        find.byType(DocumentListCard).first,
      );
      expect(firstCard.title, 'Archive_Contract_2026');
    });

    testWidgets(
      'Selection counts, select all, Merge enabled threshold, back exits',
      (WidgetTester tester) async {
        final container = await pumpApp(tester);
        await tester.longPress(find.text('Client_Ledger_2026'));
        await tester.pumpAndSettle();

        expect(find.text('1 selected'), findsOneWidget);
        // Merge disabled with 1 selected: verify MergeDialog does not open
        await tester.tap(find.text('Merge'));
        await tester.pump();
        expect(find.text('Merge 1 documents'), findsNothing);

        await tester.tap(find.text('Vendor_Invoice_2026'));
        await tester.tap(find.text('Archive_Contract_2026'));
        await tester.pump();
        expect(find.text('3 selected'), findsOneWidget);

        await tester.tap(find.byTooltip('Select all'));
        await tester.pump();
        expect(find.text('7 selected'), findsOneWidget);

        // System back exits selection mode
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(container.read(selectionProvider).isSelecting, isFalse);
        expect(find.text('Folders'), findsOneWidget);
      },
    );

    testWidgets('Merge sums pages, Keep off moves to Trash, Undo restores', (
      WidgetTester tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.longPress(find.text('Client_Ledger_2026')); // 26 pgs
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vendor_Invoice_2026')); // 39 pgs -> total 65
      await tester.pump();

      await tester.tap(find.text('Merge'));
      await tester.pumpAndSettle();
      expect(find.text('Total: 65 pages'), findsOneWidget);

      // Turn off Keep original documents
      await tester.tap(find.text('Keep original documents'));
      await tester.pump();
      await tester.tap(find.text('Merge').last);
      await tester.pumpAndSettle();

      expect(find.text('Documents merged'), findsOneWidget);
      expect(find.text('Merged Document'), findsOneWidget);
      expect(container.read(libraryStoreProvider).rootDocuments.length, 6);
      expect(
        container.read(trashProvider).items.any((t) => t.title == 'Vendor_Invoice_2026'),
        isTrue,
      );

      // Undo restores originals & removes merged
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(container.read(libraryStoreProvider).rootDocuments.length, 7);
      expect(find.text('Merged Document'), findsNothing);
    });

    testWidgets('Bulk delete confirms, shows Undo toast, and restores on Undo', (
      WidgetTester tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.longPress(find.text('Client_Ledger_2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vendor_Invoice_2026'));
      await tester.pump();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Move 2 documents to Trash?'), findsOneWidget);

      await tester.tap(find.text('Move to Trash'));
      await tester.pumpAndSettle();
      expect(find.text('2 documents moved to Trash'), findsOneWidget);
      expect(container.read(libraryStoreProvider).rootDocuments.length, 5);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(container.read(libraryStoreProvider).rootDocuments.length, 7);
    });

    testWidgets('Move updates folder count and reverses on Undo', (
      WidgetTester tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.longPress(find.text('Client_Ledger_2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vendor_Invoice_2026'));
      await tester.pump();

      await tester.tap(find.text('Move'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Client Files').last);
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Move'));
      await tester.pumpAndSettle();

      expect(find.text('Moved 2 documents to Client Files'), findsOneWidget);
      expect(
        container.read(libraryStoreProvider).folderItemCount('folder_client_files'),
        6,
      );
      expect(container.read(libraryStoreProvider).rootDocuments.length, 5);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(
        container.read(libraryStoreProvider).folderItemCount('folder_client_files'),
        4,
      );
      expect(container.read(libraryStoreProvider).rootDocuments.length, 7);
    });

    testWidgets('Document options Duplicate and Favourites work', (
      WidgetTester tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.tap(find.byTooltip('Options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(find.text('Document duplicated'), findsOneWidget);
      expect(find.text('Client_Ledger_2026 (copy)'), findsOneWidget);

      await tester.tap(find.byTooltip('Options').first);
      await tester.pumpAndSettle();
      expect(find.text('Add to favourites'), findsOneWidget);
      await tester.tap(find.text('Add to favourites'));
      await tester.pumpAndSettle();
      expect(
        container
            .read(libraryStoreProvider)
            .rootDocuments
            .firstWhere((d) => d.title == 'Client_Ledger_2026 (copy)')
            .isFavorite,
        isTrue,
      );

      await tester.tap(find.byTooltip('Options').first);
      await tester.pumpAndSettle();
      expect(find.text('Remove from favourites'), findsOneWidget);
    });

    testWidgets('MergeDialog drag handle reorders documents in the list', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await tester.longPress(find.text('Client_Ledger_2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vendor_Invoice_2026'));
      await tester.pump();

      await tester.tap(find.text('Merge'));
      await tester.pumpAndSettle();

      final Finder firstRowTitle = find.descendant(
        of: find.byType(ReorderableListView),
        matching: find.text('Client_Ledger_2026'),
      );
      final Finder secondRowTitle = find.descendant(
        of: find.byType(ReorderableListView),
        matching: find.text('Vendor_Invoice_2026'),
      );

      expect(
        tester.getTopLeft(firstRowTitle).dy,
        lessThan(tester.getTopLeft(secondRowTitle).dy),
      );

      await tester.timedDrag(
        find.byIcon(Symbols.drag_handle_rounded).first,
        const Offset(0, 75),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(secondRowTitle).dy,
        lessThan(tester.getTopLeft(firstRowTitle).dy),
      );
    });
  });
}
