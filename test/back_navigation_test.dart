import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'helpers/test_app_helper.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/features/about/presentation/screens/about_screen.dart';
import 'package:docscanner/features/account/presentation/screens/account_screen.dart';
import 'package:docscanner/features/account/presentation/screens/delete_account_screen.dart';
import 'package:docscanner/features/annotation/presentation/screens/annotation_editor_screen.dart';
import 'package:docscanner/features/app_lock/presentation/screens/app_lock_settings_screen.dart';
import 'package:docscanner/features/backup/presentation/screens/backup_sync_screen.dart';
import 'package:docscanner/features/document_viewer/presentation/screens/page_manager_screen.dart';
import 'package:docscanner/features/document_viewer/presentation/screens/saved_document_viewer_screen.dart';
import 'package:docscanner/features/folders/presentation/screens/folder_detail_screen.dart';
import 'package:docscanner/features/help/presentation/screens/help_screen.dart';
import 'package:docscanner/features/home/application/selection_provider.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/import_export/presentation/screens/document_import_export_screen.dart';
import 'package:docscanner/features/legal/presentation/screens/legal_screen.dart';
import 'package:docscanner/features/library/presentation/screens/all_documents_screen.dart';
import 'package:docscanner/features/library/presentation/screens/favourites_screen.dart';
import 'package:docscanner/features/local_backup/presentation/screens/local_backup_screen.dart';
import 'package:docscanner/features/ocr/presentation/screens/ocr_result_screen.dart';
import 'package:docscanner/features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart';
import 'package:docscanner/features/pdf_tools/application/pdf_viewer_providers.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/compress_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/images_to_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/merge_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/page_size_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_viewer_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/rotate_delete_pages_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/split_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/text_to_pdf_screen.dart';
import 'package:docscanner/features/premium/presentation/screens/premium_screen.dart';
import 'package:docscanner/features/qr/presentation/screens/qr_generator_screen.dart';
import 'package:docscanner/features/qr/presentation/screens/qr_history_screen.dart';
import 'package:docscanner/features/search/presentation/screens/search_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/app_language_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/pdf_settings_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/saved_emails_screen.dart';
import 'package:docscanner/features/settings/presentation/screens/settings_screen.dart';
import 'package:docscanner/features/signature/presentation/screens/sign_placement_screen.dart';
import 'package:docscanner/features/signature/presentation/screens/signature_manager_screen.dart';
import 'package:docscanner/features/storage/presentation/screens/storage_screen.dart';
import 'package:docscanner/features/support/presentation/screens/feedback_screen.dart';
import 'package:docscanner/features/system_states/presentation/screens/not_found_screen.dart';
import 'package:docscanner/features/tags/presentation/screens/manage_tags_screen.dart';
import 'package:docscanner/features/themes/presentation/screens/themes_screen.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:docscanner/features/watermark/presentation/screens/watermark_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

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

  group('Single-hop push and system Back across 32 routes', () {
    final List<({String route, Type screen})> routes = <({String route, Type screen})>[
      (route: AppRoutes.search, screen: SearchScreen),
      (route: AppRoutes.folderDetailPath('folder_client_files'), screen: FolderDetailScreen),
      (route: AppRoutes.favourites, screen: FavouritesScreen),
      (route: AppRoutes.allDocuments, screen: AllDocumentsScreen),
      (route: AppRoutes.manageTags, screen: ManageTagsScreen),
      (route: '${AppRoutes.pageManager}?id=doc_1', screen: PageManagerScreen),
      (route: '${AppRoutes.savedViewer}?id=doc_1', screen: SavedDocumentViewerScreen),
      (route: AppRoutes.pdfViewer, screen: PdfViewerScreen),
      (route: AppRoutes.ocrResult, screen: OcrResultScreen),
      (route: AppRoutes.ocrLanguages, screen: OcrLanguageManagerScreen),
      (route: AppRoutes.signatures, screen: SignatureManagerScreen),
      (route: '${AppRoutes.signPlacement}?docId=doc_1', screen: SignPlacementScreen),
      (route: '${AppRoutes.annotate}?docId=doc_1', screen: AnnotationEditorScreen),
      (route: '${AppRoutes.watermark}?docId=doc_1', screen: WatermarkScreen),
      (route: AppRoutes.pdfToolsHub, screen: PdfToolsHubScreen),
      (route: '${AppRoutes.mergePdf}?source=pdf_annual', screen: MergePdfScreen),
      (route: '${AppRoutes.splitPdf}?source=pdf_annual', screen: SplitPdfScreen),
      (route: '${AppRoutes.compressPdf}?source=pdf_annual', screen: CompressPdfScreen),
      (route: '${AppRoutes.pdfPageSize}?source=pdf_annual', screen: PageSizeScreen),
      (route: '${AppRoutes.pdfPages}?source=pdf_annual', screen: RotateDeletePagesScreen),
      (route: AppRoutes.imagesToPdf, screen: ImagesToPdfScreen),
      (route: AppRoutes.textToPdf, screen: TextToPdfScreen),
      (route: AppRoutes.qrHistory, screen: QrHistoryScreen),
      (route: AppRoutes.qrGenerator, screen: QrGeneratorScreen),
      (route: AppRoutes.trash, screen: TrashScreen),
      (route: AppRoutes.settings, screen: SettingsScreen),
      (route: AppRoutes.themes, screen: ThemesScreen),
      (route: AppRoutes.premium, screen: PremiumScreen),
      (route: AppRoutes.backup, screen: BackupSyncScreen),
      (route: AppRoutes.localBackup, screen: LocalBackupScreen),
      (route: AppRoutes.importExport, screen: DocumentImportExportScreen),
      (route: AppRoutes.pdfSettings, screen: PdfSettingsScreen),
      (route: AppRoutes.savedEmails, screen: SavedEmailsScreen),
      (route: AppRoutes.appLanguage, screen: AppLanguageScreen),
      (route: AppRoutes.appLockSettings, screen: AppLockSettingsScreen),
      (route: AppRoutes.help, screen: HelpScreen),
      (route: AppRoutes.feedback, screen: FeedbackScreen),
      (route: AppRoutes.about, screen: AboutScreen),
      (route: AppRoutes.privacy, screen: LegalScreen),
      (route: AppRoutes.terms, screen: LegalScreen),
      (route: AppRoutes.storage, screen: StorageScreen),
      (route: AppRoutes.account, screen: AccountScreen),
      (route: AppRoutes.deleteAccount, screen: DeleteAccountScreen),
    ];

    testWidgets('all 43 primary & sub-screens push and pop back to Home cleanly', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);

      for (final ({String route, Type screen}) item in routes) {
        router.push(item.route);
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byType(item.screen),
          findsOneWidget,
          reason: 'Expected ${item.screen} after pushing ${item.route}',
        );

        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byType(HomeScreen),
          findsOneWidget,
          reason: 'Expected HomeScreen after handlePopRoute from ${item.route}',
        );
        expect(router.canPop(), isFalse, reason: 'Residual stack for ${item.route}');
      }
    });
  });

  group('Multi-hop navigation chains unwind in exact order', () {
    testWidgets('deep chains unwind step by step back to Home', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      final List<List<({String route, Type screen})>> chains = [
        [
          (route: AppRoutes.settings, screen: SettingsScreen),
          (route: AppRoutes.localBackup, screen: LocalBackupScreen),
          (route: AppRoutes.backup, screen: BackupSyncScreen),
        ],
        [
          (route: AppRoutes.settings, screen: SettingsScreen),
          (route: AppRoutes.storage, screen: StorageScreen),
          (route: AppRoutes.trash, screen: TrashScreen),
        ],
        [
          (route: AppRoutes.settings, screen: SettingsScreen),
          (route: AppRoutes.account, screen: AccountScreen),
          (route: AppRoutes.deleteAccount, screen: DeleteAccountScreen),
        ],
        [
          (route: '${AppRoutes.pageManager}?id=doc_1', screen: PageManagerScreen),
          (route: '${AppRoutes.savedViewer}?id=doc_1', screen: SavedDocumentViewerScreen),
          (route: '${AppRoutes.watermark}?docId=doc_1', screen: WatermarkScreen),
        ],
        [
          (route: AppRoutes.pdfToolsHub, screen: PdfToolsHubScreen),
          (route: '${AppRoutes.splitPdf}?source=pdf_annual', screen: SplitPdfScreen),
        ],
      ];

      for (final List<({String route, Type screen})> chain in chains) {
        for (final ({String route, Type screen}) hop in chain) {
          router.push(hop.route);
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(hop.screen), findsOneWidget);
        }
        for (int i = chain.length - 1; i >= 0; i--) {
          await tester.binding.handlePopRoute();
          await tester.pump(const Duration(milliseconds: 350));
          if (i > 0) {
            expect(find.byType(chain[i - 1].screen), findsOneWidget);
          } else {
            expect(find.byType(HomeScreen), findsOneWidget);
          }
        }
      }
    });
  });

  group('Deep links always return to Home on Back', () {
    final List<({String uri, Type screen})> deepLinks = <({String uri, Type screen})>[
      (uri: 'docscanner:///settings', screen: SettingsScreen),
      (uri: 'docscanner:///settings/pdf', screen: PdfSettingsScreen),
      (uri: 'docscanner:///backup/local', screen: LocalBackupScreen),
      (uri: 'docscanner:///import-export', screen: DocumentImportExportScreen),
      (uri: 'docscanner:///viewer/pages?id=doc_1', screen: PageManagerScreen),
      (uri: 'docscanner:///page-manager?id=doc_1', screen: PageManagerScreen),
      (uri: 'docscanner:///folders/folder_client_files', screen: FolderDetailScreen),
      (uri: 'docscanner:///trash', screen: TrashScreen),
      (uri: 'docscanner:///help', screen: HelpScreen),
      (uri: 'docscanner:///pdf-tools/merge?source=pdf_annual', screen: MergePdfScreen),
    ];

    testWidgets('10 deep links stack over Home and pop back to Home via handlePopRoute', (
      WidgetTester tester,
    ) async {
      for (final ({String uri, Type screen}) link in deepLinks) {
        final GoRouter router = createRouter(initialLocation: link.uri);
        await tester.pumpWidget(_app(router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          find.byType(link.screen),
          findsOneWidget,
          reason: 'Deep link ${link.uri} should display ${link.screen}',
        );
        expect(router.canPop(), isTrue, reason: '${link.uri} should have /home beneath it');

        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byType(HomeScreen),
          findsOneWidget,
          reason: 'Popping ${link.uri} should return to HomeScreen',
        );
      }
    });

    testWidgets('BackTitleBar falls back to Home when route has no back stack', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.pdfSettings);
      await tester.pumpWidget(_app(router));
      await tester.pump();
      expect(find.byType(PdfSettingsScreen), findsOneWidget);

      await tester.tap(find.byIcon(Symbols.arrow_back_ios_new_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('unknown deep link shows NotFoundScreen and Go to Home works', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: 'docscanner:///nope');
      await tester.pumpWidget(_app(router));
      await tester.pump();
      expect(find.byType(NotFoundScreen), findsOneWidget);

      await tester.tap(find.text('Go to Home'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('PopScope, Drawer, Selection & Unsaved Draft Guards', () {
    testWidgets('Home Drawer closes on system back without leaving Home', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      await tester.tap(find.byTooltip('Menu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(Drawer), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);
    });

    testWidgets('Home selection mode exits on system back', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      container.read(selectionProvider.notifier).start('doc_1');
      await tester.pump();
      expect(container.read(selectionProvider).isSelecting, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(container.read(selectionProvider).isSelecting, isFalse);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Trash selection mode exits on system back instead of popping Trash', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      router.push(AppRoutes.trash);
      await tester.pump(const Duration(milliseconds: 350));
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(TrashScreen)),
      );
      container.read(trashProvider.notifier).startSelect('doc_1');
      await tester.pump();
      expect(container.read(trashProvider).isSelecting, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(TrashScreen), findsOneWidget);
      expect(container.read(trashProvider).isSelecting, isFalse);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('PdfViewer search closes on system back before popping screen', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      router.push(AppRoutes.pdfViewer);
      await tester.pump(const Duration(milliseconds: 350));
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(PdfViewerScreen)),
      );
      container.read(pdfViewerProvider.notifier).setSearchActive(true);
      await tester.pump();
      expect(container.read(pdfViewerProvider).searchActive, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(PdfViewerScreen), findsOneWidget);
      expect(container.read(pdfViewerProvider).searchActive, isFalse);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('FeedbackScreen dirty draft prompts Discard confirmation on system back', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      router.push(AppRoutes.feedback);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(
        find.byType(TextField).first,
        'Some unsent draft feedback',
      );
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Discard your message?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FeedbackScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Discard'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Home Search icon pushes SearchScreen and Back returns to Home', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(initialLocation: AppRoutes.home);
      await tester.pumpWidget(_app(router));
      await tester.pump();

      await tester.tap(find.byTooltip('Search'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SearchScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets(
      'ExpandableSearchTitleBar closes search & clears query on Back before popping (Help, PDF Hub, App Language)',
      (WidgetTester tester) async {
        final List<({String route, Type screen, String query})> targets =
            <({String route, Type screen, String query})>[
              (route: AppRoutes.help, screen: HelpScreen, query: 'backup'),
              (
                route: AppRoutes.pdfToolsHub,
                screen: PdfToolsHubScreen,
                query: 'merge',
              ),
              (
                route: AppRoutes.appLanguage,
                screen: AppLanguageScreen,
                query: 'Hindi',
              ),
            ];

        for (final ({String route, Type screen, String query}) t in targets) {
          final GoRouter router = createRouter(initialLocation: AppRoutes.home);
          await tester.pumpWidget(_app(router));
          await tester.pump();

          router.push(t.route);
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(t.screen), findsOneWidget);
          expect(find.byType(TextField), findsNothing);

          // Open search and type a query.
          await tester.tap(find.byTooltip('Search'));
          await tester.pump();
          await tester.enterText(find.byType(TextField), t.query);
          await tester.pump();
          expect(find.byTooltip('Close search'), findsOneWidget);

          // First Back closes search & clears query, staying on screen.
          await tester.binding.handlePopRoute();
          await tester.pump();
          expect(find.byType(t.screen), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
          expect(find.byTooltip('Search'), findsOneWidget);

          // Second Back leaves the screen back to Home.
          await tester.binding.handlePopRoute();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(HomeScreen), findsOneWidget);
        }
      },
    );
  });
}
