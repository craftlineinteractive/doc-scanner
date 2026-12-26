import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/export/domain/export_options.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/library/domain/document_details.dart';
import 'package:docscanner/features/library/domain/favourites_rules.dart';
import 'package:docscanner/features/library/domain/home_sections.dart';
import 'package:docscanner/features/library/presentation/sheets/document_details_sheet.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/application/settings_sub_providers.dart';
import 'package:docscanner/features/settings/domain/app_language.dart';
import 'package:docscanner/features/settings/domain/email_rules.dart';
import 'package:docscanner/features/settings/domain/pdf_defaults.dart';
import 'package:docscanner/features/settings/presentation/sheets/to_email_sheet.dart';
import 'package:docscanner/features/tags/application/tags_store.dart';
import 'package:docscanner/features/tags/domain/tag.dart';
import 'package:docscanner/features/tags/domain/tag_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'helpers/test_app_helper.dart';
import 'package:docscanner/features/settings/domain/app_date_formatter.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M17 Pure Unit Tests', () {
    test('validateTagName enforces length, forbidden chars, and uniqueness', () {
      expect(validateTagName('  ', const <Tag>[]).error, 'Enter a tag name');
      expect(
        validateTagName('a' * 25, const <Tag>[]).error,
        'Tag name is too long (max 24 characters)',
      );
      expect(
        validateTagName('Work#1', const <Tag>[]).error,
        'Tag name can\'t contain # , ; / \\',
      );
      const List<Tag> existing = <Tag>[
        Tag(id: 't1', name: 'Invoice', colorKey: 'orange'),
      ];
      expect(
        validateTagName('invoice', existing).error,
        'A tag with this name already exists',
      );
      expect(validateTagName('Invoice', existing, excludeId: 't1').isValid, isTrue);
      expect(validateTagName('  Receipts  ', existing).trimmed, 'Receipts');
    });

    test('computeTriState and applyTagSelection handle tri-state and 10-tag cap', () {
      expect(
        computeTriState(<Set<String>>[
          <String>{'a'},
          <String>{'a', 'b'},
        ], 'a'),
        TriChoice.all,
      );
      expect(
        computeTriState(<Set<String>>[
          <String>{'a'},
          <String>{'b'},
        ], 'a'),
        TriChoice.some,
      );
      expect(
        computeTriState(<Set<String>>[
          <String>{'b'},
          <String>{'c'},
        ], 'a'),
        TriChoice.none,
      );

      final TagAssignmentResult ok = applyTagSelection(
        <String, Set<String>>{
          'd1': <String>{'t1', 't2'},
          'd2': <String>{'t2'},
        },
        <String, TriChoice>{
          't1': TriChoice.some, // unchanged
          't2': TriChoice.none, // removed from all
          't3': TriChoice.all, // added to all
        },
      );
      expect(ok.isValid, isTrue);
      expect(ok.updated!['d1'], <String>{'t1', 't3'});
      expect(ok.updated!['d2'], <String>{'t3'});

      final Set<String> tenTags = <String>{
        for (int i = 0; i < 10; i++) 't$i',
      };
      final TagAssignmentResult tooMany = applyTagSelection(
        <String, Set<String>>{'d1': tenTags},
        <String, TriChoice>{'t_extra': TriChoice.all},
      );
      expect(tooMany.isValid, isFalse);
      expect(tooMany.error, 'A document can have up to 10 tags');
    });

    test('favouriteDocuments sorts newest first and buildHomeSections respects toggles', () {
      ScanDocument doc(String id, bool favourite, DateTime modified) =>
          ScanDocument(
            id: id,
            title: id,
            pageCount: 1,
            isFavorite: favourite,
            modifiedAt: modified,
          );
      final List<ScanDocument> favs = favouriteDocuments(<ScanDocument>[
        doc('old', true, DateTime(2026, 10, 1)),
        doc('not', false, DateTime(2026, 11, 1)),
        doc('new', true, DateTime(2026, 11, 3)),
      ]);
      expect(favs.map((d) => d.id).toList(), <String>['new', 'old']);

      final List<HomeSectionType> defaultSections = buildHomeSections(
        config: const HomeSectionConfig(
          toolsShortcut: true,
          tags: false,
          favouriteDocuments: true,
          recentDocuments: true,
          recentOnHomeCount: 50,
        ),
        favouriteCount: 2,
      );
      expect(defaultSections, <HomeSectionType>[
        HomeSectionType.banner,
        HomeSectionType.tools,
        HomeSectionType.folders,
        HomeSectionType.documents,
      ]);

      final List<HomeSectionType> allSections = buildHomeSections(
        config: const HomeSectionConfig(
          toolsShortcut: true,
          tags: true,
          favouriteDocuments: true,
          recentDocuments: true,
          recentOnHomeCount: 50,
        ),
        favouriteCount: 2,
      );
      expect(allSections, <HomeSectionType>[
        HomeSectionType.banner,
        HomeSectionType.tools,
        HomeSectionType.tags,
        HomeSectionType.favourites,
        HomeSectionType.folders,
        HomeSectionType.documents,
      ]);
    });

    test('buildDocumentDetails builds grouped metadata deterministically', () {
      final List<DocumentDetailsGroup> groups = buildDocumentDetails(
        document: ScanDocument(
          id: 'doc_1',
          title: 'Rent Agreement',
          pageCount: 4,
          sizeMb: 2.5,
          createdAt: DateTime(2026, 10, 9, 14, 5),
          modifiedAt: DateTime(2026, 11, 3, 14, 5),
          isSynced: true,
        ),
        folderName: null,
        tags: const <Tag>[Tag(id: 't1', name: 'Contract', colorKey: 'indigo')],
        dates: AppDateFormatter(SettingsDateTimeFormat.format1),
        now: DateTime(2026, 11, 4),
      );
      expect(groups.map((g) => g.title), <String>[
        'General',
        'Dates',
        'Location',
        'Status',
        'Tags',
      ]);
      final DocumentDetailRow loc = groups[2].rows.first;
      expect(loc.value, 'Uncategorized');
      expect(groups[2].rows[1].copyable, isTrue);
      expect(
        groups[1].rows.map((DocumentDetailRow r) => r.value),
        <String>['9 Oct 2026, 2:05 PM', 'Yesterday, 2:05 PM', 'Never'],
      );
    });

    test('email rules validate, cap at 10, reject duplicates, promote default', () {
      expect(validateEmail('').error, 'Enter an email address');
      expect(validateEmail('bad@').error, 'Enter a valid email address');
      expect(validateEmail(' User@Example.com ').normalized, 'user@example.com');

      List<SavedEmail> list = <SavedEmail>[];
      for (int i = 0; i < 10; i++) {
        final SavedEmailsMutationResult res = addSavedEmail(
          list,
          'u$i@test.com',
          'id_$i',
        );
        expect(res.isValid, isTrue);
        list = res.items!;
      }
      expect(list.first.isDefault, isTrue);
      expect(
        addSavedEmail(list, 'extra@test.com', 'id_10').error,
        'You can save up to 10 addresses',
      );
      final List<SavedEmail> afterDelete = deleteSavedEmail(list, 'id_0');
      expect(afterDelete.length, 9);
      expect(afterDelete.first.isDefault, isTrue);
    });

    test('searchAppLanguages matches both English and native names', () {
      expect(searchAppLanguages('').length, kAppLanguages.length);
      expect(searchAppLanguages('हिन्दी').single.code, 'hi');
      expect(searchAppLanguages('german').single.code, 'de');
      expect(searchAppLanguages('Klingon'), isEmpty);
    });
  });

  group('M17 Widget & Integration Tests', () {
    Widget buildApp(String route) {
      final GoRouter router = createRouter(initialLocation: route);
      return demoTestScope(
        child: MaterialApp.router(routerConfig: router),
      );
    }

    testWidgets('ManageTagsScreen shows 6 seeded tags and supports delete + Undo', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2700);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(buildApp(AppRoutes.manageTags));
      await tester.pumpAndSettle();

      expect(find.text('Invoice'), findsOneWidget);
      expect(find.text('Contract'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.byTooltip('Tag options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Invoice'), findsNothing);
      expect(find.text('Tag deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Invoice'), findsOneWidget);
    });

    testWidgets('FavouritesScreen unfavourites a doc and restores on Undo', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildApp(AppRoutes.favourites));
      await tester.pumpAndSettle();

      expect(find.text('Favourites'), findsOneWidget);
      final Finder starBtn = find.byTooltip('Remove from favourites').first;
      await tester.tap(starBtn);
      await tester.pumpAndSettle();

      expect(find.text('Removed from favourites'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove from favourites'), findsWidgets);
    });

    testWidgets('PdfSettingsScreen selection flows into ExportOptionsNotifier', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = createDemoContainer();
      addTearDown(container.dispose);

      container
          .read(pdfDefaultsProvider.notifier)
          .setPageSize(PdfDefaultPageSize.letter);
      container
          .read(exportOptionsProvider.notifier)
          .configure(title: 'Test Doc', pageCount: 3);

      final ExportOptions opts = container.read(exportOptionsProvider).options;
      expect(opts.pageSize, ExportPageSize.letter);

      container.read(settingsProvider.notifier).resetSettings();
      expect(
        container.read(pdfDefaultsProvider).pageSize,
        PdfDefaultPageSize.a4,
      );
      expect(container.read(tagsStoreProvider).tags.length, 6);
      expect(container.read(libraryStoreProvider).documents.length, 22);
    });

    testWidgets('AppLanguageScreen filters by Hindi and updates provider', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildApp(AppRoutes.appLanguage));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Hindi');
      await tester.pumpAndSettle();
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.text('Français'), findsNothing);

      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      expect(find.text('Language set to Hindi'), findsOneWidget);
    });

    testWidgets('SavedEmailsScreen validates, deletes via button, and shows ToEmailSheet warning', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildApp(AppRoutes.savedEmails));
      await tester.pumpAndSettle();

      expect(find.text('accounts@example.com'), findsOneWidget);
      expect(find.text('me@example.com'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete me@example.com'));
      await tester.pumpAndSettle();
      expect(find.text('Removed me@example.com'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('me@example.com'), findsOneWidget);

      await tester.pumpWidget(
        demoTestScope(
          child: MaterialApp(
            home: Scaffold(
              body: ToEmailSheet(documentTitle: 'Big Scan', sizeMb: 24.5),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('exceeds 20 MB'), findsOneWidget);
    });

    testWidgets('LibraryDocumentDetailsSheet renders grouped metadata and copyable path', (
      WidgetTester tester,
    ) async {
      final ScanDocument doc = ScanDocument(
        id: 'doc_1',
        title: 'Tax Return 2026',
        modifiedAt: DateTime(2026, 11, 3),
        pageCount: 4,
        sizeMb: 1.8,
        isSynced: true,
      );
      await tester.pumpWidget(
        demoTestScope(
          child: MaterialApp(
            home: Scaffold(
              body: LibraryDocumentDetailsSheet(document: doc),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('General'), findsOneWidget);
      expect(find.text('Dates'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.byTooltip('Copy path'), findsOneWidget);
    });
  });
}
