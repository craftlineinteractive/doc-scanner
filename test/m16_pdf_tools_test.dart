import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/export/presentation/dialogs/set_password_dialog.dart';
import 'package:docscanner/features/pdf_tools/application/tool_job_controller.dart';
import 'package:docscanner/features/pdf_tools/data/mock_pdf_sources.dart';
import 'package:docscanner/features/pdf_tools/domain/compression_estimator.dart';
import 'package:docscanner/features/pdf_tools/domain/images_to_pdf_spec.dart';
import 'package:docscanner/features/pdf_tools/domain/merge_plan.dart';
import 'package:docscanner/features/pdf_tools/domain/page_edit_state.dart';
import 'package:docscanner/features/pdf_tools/domain/page_range_parser.dart';
import 'package:docscanner/features/pdf_tools/domain/page_size_spec.dart';
import 'package:docscanner/features/pdf_tools/domain/pdf_password_checker.dart';
import 'package:docscanner/features/pdf_tools/domain/pdf_source.dart';
import 'package:docscanner/features/pdf_tools/domain/pdf_tools_repository.dart';
import 'package:docscanner/features/pdf_tools/domain/split_plan.dart';
import 'package:docscanner/features/pdf_tools/domain/text_pagination.dart';
import 'package:docscanner/features/pdf_tools/domain/tool_job.dart';
import 'package:docscanner/features/pdf_tools/domain/zip_estimator.dart';
import 'package:docscanner/features/pdf_tools/presentation/dialogs/unlock_dialog.dart';
import 'package:docscanner/features/pdf_tools/presentation/flows/pdf_protection_flows.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/compress_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/images_to_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/merge_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/page_size_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/rotate_delete_pages_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/split_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/text_to_pdf_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/tool_result_screen.dart';
import 'package:docscanner/features/premium/presentation/screens/premium_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('M16 Pure Unit Tests: PDF Tools Domain', () {
    test('parsePageRanges and expandPages handle valid and error cases', () {
      final PageRangeParseResult ok = parsePageRanges('1-3, 5, 8-10, ', 12);
      expect(ok.isValid, isTrue);
      expect(ok.ranges!.length, 3);
      expect(expandPages(ok.ranges!), <int>[1, 2, 3, 5, 8, 9, 10]);

      expect(parsePageRanges('   ', 12).error, 'Enter page numbers');
      expect(
        parsePageRanges('1-a', 12).error,
        'Use numbers, commas and hyphens only',
      );
      expect(parsePageRanges('5-3', 12).error, 'Invalid range 5-3');
      expect(
        parsePageRanges('15', 12).error,
        'Page 15 is out of range (1-12)',
      );
      expect(parsePageRanges('0-2', 12).error, 'Pages start at 1');

      final String tooMany = List<String>.filled(101, '1').join(',');
      expect(parsePageRanges(tooMany, 12).error, 'Too many ranges');
    });

    test('validateMerge enforces min 2, max 20, max 500 pages & unlock', () {
      final PdfSource s1 = kMockPdfSources.first;
      final PdfSource locked = kMockPdfSources[4];

      expect(validateMerge(<PdfSource>[s1], <String>{}).error, 'Add at least 2 PDFs');
      expect(
        validateMerge(List<PdfSource>.filled(21, s1), <String>{}).error,
        'You can merge up to 20 files at a time',
      );
      const PdfSource huge = PdfSource(
        id: 'big',
        name: 'big.pdf',
        pageCount: 300,
        sizeMb: 10.0,
      );
      expect(
        validateMerge(<PdfSource>[huge, huge], <String>{}).error,
        'Merged file would exceed 500 pages',
      );
      expect(
        validateMerge(<PdfSource>[s1, locked], <String>{}).error,
        'Bank_Statement_Oct.pdf is locked. Unlock it first.',
      );
      expect(
        validateMerge(<PdfSource>[s1, locked], <String>{locked.id}).isValid,
        isTrue,
      );
    });

    test('buildSplitPlan covers all 4 modes and error guards', () {
      expect(
        buildSplitPlan(SplitMode.ranges, 1, rangesInput: '1').error,
        'This PDF has only one page',
      );
      expect(
        buildSplitPlan(SplitMode.everyN, 12, n: 12).error,
        'Enter a number from 1 to 11',
      );
      expect(
        buildSplitPlan(SplitMode.everyN, 12, n: 4).outputs.length,
        3,
      );
      expect(
        buildSplitPlan(SplitMode.singlePages, 101).error,
        'This would create more than 100 files',
      );
      expect(
        buildSplitPlan(SplitMode.singlePages, 4).outputs.length,
        4,
      );
      expect(
        buildSplitPlan(SplitMode.extractSelected, 6).error,
        'Select at least one page',
      );
      expect(
        buildSplitPlan(
          SplitMode.extractSelected,
          6,
          selectedPages: <int>[4, 2],
        ).outputs.first.pages,
        <int>[2, 4],
      );
    });

    test('compression, page size fitRect, page edits, images, text, zip & naming', () {
      expect(estimateCompressed(3.4, CompressionLevel.recommended), lessThanOrEqualTo(3.4));
      expect(compressionSavingsPercent(10.0, 9.6), 4);
      expect(isAlreadyOptimized(10.0, 9.6), isTrue);

      final CustomSizeValidation badW = validateCustomSize('20', '297');
      expect(badW.widthError, 'Width must be between 50 and 1000 mm');
      expect(badW.heightError, isNull);

      const PureRect box = PureRect(0, 0, 100, 200);
      final PureRect fitted = fitRect(box, 1.0, PageFitMode.fit);
      expect(fitted.width, 100);
      expect(fitted.height, 100);
      final PureRect filled = fitRect(box, 1.0, PageFitMode.fill);
      expect(filled.height, 200);
      final PureRect stretched = fitRect(box, 1.0, PageFitMode.stretch);
      expect(stretched.width, 100);
      expect(stretched.height, 200);

      PageEditState edit = PageEditState.initial(3);
      edit = edit.rotate(<int>{0}, clockwise: true);
      edit = edit.delete(<int>{1});
      expect(edit.summaryText, '1 page rotated, 1 page deleted');
      expect(
        edit.delete(<int>{0, 2}).error,
        'A PDF needs at least one page',
      );
      edit = edit.undo();
      expect(edit.deletedCount, 0);
      edit = edit.redo();
      expect(edit.deletedCount, 1);
      edit = edit.restore(<int>{1});
      expect(edit.deletedCount, 0);

      expect(validateImages(const <ImageItem>[]), 'Add at least 1 image');
      expect(
        estimateImagesPdfMb(kMockGalleryImages.take(4).toList(), ImagePdfQuality.high),
        closeTo(2.4, 0.01),
      );
      expect(validatePdfText('  '), 'Enter some text');
      expect(
        validatePdfText('a' * 20001),
        'Text is too long (max 20000 characters)',
      );
      expect(estimateTextPages(3300, TextPdfFontSize.small), 2);
      expect(estimateTextPages(3300, TextPdfFontSize.medium), 2);
      expect(estimateTextPages(3300, TextPdfFontSize.large), 2);
      expect(estimateZipMb(4, 1.0, ZipContent.pagesPng), closeTo(2.8, 0.01));
      expect(
        uniqueName('Merged_Document', <String>['Merged_Document', 'Merged_Document (2)']),
        'Merged_Document (3)',
      );
      const MockPdfPasswordChecker checker = MockPdfPasswordChecker();
      expect(checker.matches('pdf_bank', 'demo1234'), isTrue);
      expect(checker.matches('pdf_bank', 'wrong'), isFalse);
      expect(checker.matches('pdf_bank', ''), isFalse);
    });
  });

  group('M16 Controller & Widget Tests', () {
    test('ToolJobController handles success, cancel, and forced failure', () async {
      final ProviderContainer c = ProviderContainer(
        overrides: [
          toolJobDurationProvider.overrideWithValue(
            const Duration(milliseconds: 10),
          ),
        ],
      );
      addTearDown(c.dispose);
      const ToolResult res = ToolResult(
        title: 'Done',
        fileNames: <String>['out.pdf'],
        sizeLabel: '1.0 MB',
        pageCount: 2,
      );
      c.read(toolJobControllerProvider.notifier).start(
            label: 'Working...',
            result: res,
          );
      expect(c.read(toolJobControllerProvider), isA<ToolJobRunning>());
      c.read(toolJobControllerProvider.notifier).cancel();
      expect(c.read(toolJobControllerProvider), isA<ToolJobCancelled>());

      c.read(toolJobControllerProvider.notifier).start(
            label: 'Working...',
            result: res,
          );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(c.read(toolJobControllerProvider), isA<ToolJobSuccess>());

      final ProviderContainer failC = ProviderContainer(
        overrides: [
          toolJobDurationProvider.overrideWithValue(
            const Duration(milliseconds: 10),
          ),
          toolJobForceFailureProvider.overrideWithValue(true),
        ],
      );
      addTearDown(failC.dispose);
      failC.read(toolJobControllerProvider.notifier).start(
            label: 'Working...',
            result: res,
          );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(failC.read(toolJobControllerProvider), isA<ToolJobFailed>());
    });

    testWidgets('MergePdfScreen validates 1 file, unlocks locked file, and runs job', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = ProviderContainer(
        overrides: [
          toolJobDurationProvider.overrideWithValue(
            const Duration(milliseconds: 5),
          ),
        ],
      );
      addTearDown(c.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            home: MergePdfScreen(initialState: 'single'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add at least 2 PDFs'), findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Merge PDFs')).onPressed,
        isNull,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            home: MergePdfScreen(initialState: 'locked'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Locked'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(UnlockDialog),
          matching: find.byType(TextField),
        ),
        'demo1234',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Unlock'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Merge PDFs'),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Merge PDFs'));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.byType(ToolResultScreen), findsOneWidget);
      expect(find.text('PDFs merged'), findsOneWidget);
    });

    testWidgets('Split, Compress, PageSize, RotateDelete, Images, Text, Hub & Protection flows work', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Split error
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: SplitPdfScreen(initialState: 'rangesError')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Page 15 is out of range (1-12)'), findsWidgets);
      expect(
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Split PDF')).onPressed,
        isNull,
      );

      // Compress Maximum warning + Already Optimised banner
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: CompressPdfScreen(initialState: 'maximum')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Images may look softer'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CompressPdfScreen(initialState: 'alreadyOptimized'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This file is already well optimised. Compression may not reduce its size much.',
        ),
        findsOneWidget,
      );

      // PageSize Custom error
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: PageSizeScreen(initialState: 'customError')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Width must be between 50 and 1000 mm'), findsWidgets);

      // RotateDeletePagesScreen delete all guard & discard dialog
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: RotateDeletePagesScreen(initialSourceId: 'pdf_passport'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save changes')).onPressed,
        isNull,
      );
      await tester.tap(find.text('Select all'));
      await tester.pump();
      await tester.tap(find.byTooltip('Delete pages'));
      await tester.pump();
      expect(find.text('A PDF needs at least one page'), findsOneWidget);

      // ImagesToPdfScreen & TextToPdfScreen disabled states
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: ImagesToPdfScreen(initialState: 'empty')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add at least 1 image'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: TextToPdfScreen(initialState: 'empty')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enter some text'), findsWidgets);

      // Hub search filter + Drawer PDF Tools opens Hub
      final router = createRouter(initialLocation: AppRoutes.drawerToolsOther);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [routerProvider.overrideWithValue(router)],
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('PDF Tools'),
        100,
        scrollable: find.descendant(
          of: find.byType(AppDrawer),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('PDF Tools'));
      await tester.pumpAndSettle();
      expect(find.byType(PdfToolsHubScreen), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'xyz');
      await tester.pump();
      expect(find.text('No tools found'), findsOneWidget);
    });

    testWidgets('AddPasswordFlow routes free user to Paywall and premium to SetPasswordDialog', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final router = createRouter(initialLocation: AppRoutes.pdfToolsHub);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [routerProvider.overrideWithValue(router)],
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Pass'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annual_Report_2026_Q3.pdf'));
      await tester.pumpAndSettle();
      expect(find.byType(PremiumScreen), findsOneWidget);

      // Premium user -> SetPasswordDialog
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (BuildContext ctx) => Consumer(
                builder: (_, WidgetRef ref, _) => ElevatedButton(
                  onPressed: () => runAddPasswordFlow(
                    ctx,
                    ref,
                    source: kMockPdfSources.first,
                  ),
                  child: const Text('Go'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(find.byType(SetPasswordDialog), findsOneWidget);
    });
  });
}
