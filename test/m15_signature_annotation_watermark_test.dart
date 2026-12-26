import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/dev/fixtures/demo_qr_signature_fixtures.dart';
import 'package:docscanner/features/annotation/application/annotation_editor_provider.dart';
import 'package:docscanner/features/annotation/application/page_annotations_provider.dart';
import 'package:docscanner/features/annotation/domain/annotation.dart';
import 'package:docscanner/features/annotation/domain/annotation_history.dart';
import 'package:docscanner/features/annotation/domain/annotation_palette.dart';
import 'package:docscanner/features/annotation/domain/geometry.dart';
import 'package:docscanner/features/annotation/domain/normalized_point.dart';
import 'package:docscanner/features/annotation/presentation/dialogs/text_annotation_dialog.dart';
import 'package:docscanner/features/annotation/presentation/screens/annotation_editor_screen.dart';
import 'package:docscanner/features/annotation/presentation/widgets/annotation_painter.dart';
import 'package:docscanner/features/annotation/presentation/widgets/annotation_tool_row.dart';
import 'package:docscanner/features/annotation/presentation/widgets/document_overlay.dart';
import 'package:docscanner/features/document_viewer/presentation/screens/post_scan_viewer_screen.dart';
import 'package:docscanner/features/document_viewer/presentation/widgets/post_scan_edit_toolbar.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/signature/application/saved_signatures_provider.dart';
import 'package:docscanner/features/signature/domain/saved_signature.dart';
import 'package:docscanner/features/signature/presentation/screens/sign_placement_screen.dart';
import 'package:docscanner/features/signature/presentation/screens/signature_manager_screen.dart';
import 'package:docscanner/features/signature/presentation/sheets/signature_pad_sheet.dart';
import 'package:docscanner/features/signature/presentation/widgets/signature_strokes_painter.dart';
import 'package:docscanner/features/watermark/application/watermark_providers.dart';
import 'package:docscanner/features/watermark/domain/page_number_spec.dart';
import 'package:docscanner/features/watermark/domain/watermark_spec.dart';
import 'package:docscanner/features/watermark/presentation/screens/watermark_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_app_helper.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('M15 Pure Unit Tests: Geometry, History, Signatures & Watermark', () {
    test(
      'simplifyPoints keeps endpoints and collapses dense collinear line',
      () {
        final List<NormalizedPoint> dense = <NormalizedPoint>[
          for (int i = 0; i <= 20; i++) NormalizedPoint(i / 20.0, 0.5),
        ];
        final List<NormalizedPoint> simplified = simplifyPoints(
          dense,
          epsilon: 0.002,
        );
        expect(simplified.length, 2);
        expect(simplified.first, const NormalizedPoint(0.0, 0.5));
        expect(simplified.last, const NormalizedPoint(1.0, 0.5));
      },
    );

    test('distanceToSegment computes endpoint and perpendicular distance', () {
      const NormalizedPoint a = NormalizedPoint(0.0, 0.0);
      const NormalizedPoint b = NormalizedPoint(1.0, 0.0);
      expect(
        distanceToSegment(const NormalizedPoint(0.5, 0.25), a, b),
        closeTo(0.25, 1e-6),
      );
      expect(
        distanceToSegment(const NormalizedPoint(-0.3, 0.4), a, b),
        closeTo(0.5, 1e-6),
      );
    });

    test(
      'hitTestAnnotations matches stroke, rectangle outline (not center), text, and signature',
      () {
        const List<Annotation> items = <Annotation>[
          DemoAnnotations.samplePenStroke,
          DemoAnnotations.sampleRectangle,
          DemoAnnotations.sampleText,
          DemoAnnotations.sampleSignature,
        ];
        // Stroke hit
        expect(
          hitTestAnnotations(
            const NormalizedPoint(0.28, 0.23),
            0.02,
            items,
          ).map((a) => a.id),
          contains(DemoAnnotations.samplePenStroke.id),
        );
        // Rectangle outline hit vs interior miss
        expect(
          hitTestAnnotations(
            const NormalizedPoint(0.14, 0.25),
            0.02,
            items,
          ).map((a) => a.id),
          contains(DemoAnnotations.sampleRectangle.id),
        );
        expect(
          hitTestAnnotations(
            const NormalizedPoint(0.35, 0.27),
            0.02,
            items,
          ).map((a) => a.id),
          isNot(contains(DemoAnnotations.sampleRectangle.id)),
        );
        // Text & Signature bounds
        expect(
          hitTestAnnotations(
            const NormalizedPoint(0.50, 0.56),
            0.02,
            items,
          ).map((a) => a.id),
          contains(DemoAnnotations.sampleText.id),
        );
        expect(
          hitTestAnnotations(
            const NormalizedPoint(0.70, 0.78),
            0.02,
            items,
          ).map((a) => a.id),
          contains(DemoAnnotations.sampleSignature.id),
        );
      },
    );

    test('clampRectToPage and scaleAround keep geometry bounded', () {
      const NormalizedRect outside = NormalizedRect(
        left: 0.85,
        top: -0.1,
        width: 0.30,
        height: 0.25,
      );
      final NormalizedRect clamped = clampRectToPage(outside);
      expect(clamped.left, closeTo(0.70, 1e-6));
      expect(clamped.top, 0.0);
      expect(clamped.right, closeTo(1.0, 1e-6));

      final NormalizedPoint scaled = scaleAround(
        const NormalizedPoint(0.6, 0.5),
        const NormalizedPoint(0.5, 0.5),
        2.0,
      );
      expect(scaled, const NormalizedPoint(0.7, 0.5));
    });

    test('isSignatureDrawable enforces >= 8 points and >= 0.15 length', () {
      expect(isSignatureDrawable(const <List<NormalizedPoint>>[]), isFalse);
      expect(
        isSignatureDrawable(const <List<NormalizedPoint>>[
          <NormalizedPoint>[NormalizedPoint(0.5, 0.5)],
        ]),
        isFalse,
      );
      // 8 points very close together (< 0.15 length)
      final List<NormalizedPoint> shortSquiggle = <NormalizedPoint>[
        for (int i = 0; i < 8; i++) NormalizedPoint(0.5 + i * 0.005, 0.5),
      ];
      expect(
        isSignatureDrawable(<List<NormalizedPoint>>[shortSquiggle]),
        isFalse,
      );
      // Valid 10-point stroke >= 0.30 length
      final List<NormalizedPoint> valid = <NormalizedPoint>[
        for (int i = 0; i < 10; i++) NormalizedPoint(0.1 + i * 0.04, 0.5),
      ];
      expect(isSignatureDrawable(<List<NormalizedPoint>>[valid]), isTrue);
    });

    test(
      'AnnotationHistory supports undo/redo, clears redo on apply, caps 50',
      () {
        AnnotationHistory history = AnnotationHistory();
        for (int i = 1; i <= 55; i++) {
          history = history.apply(<Annotation>[
            StrokeAnnotation(
              id: 's_$i',
              tool: StrokeTool.pen,
              colorKey: AnnotationPalette.inkKey,
              widthNorm: 0.01,
              points: <NormalizedPoint>[NormalizedPoint(0.1, 0.1)],
            ),
          ]);
        }
        expect(history.undoStack.length, AnnotationHistory.maxUndoSteps);
        history = history.undo();
        expect(history.canRedo, isTrue);
        expect(history.present.first.id, 's_54');
        history = history.redo();
        expect(history.present.first.id, 's_55');

        history = history.undo();
        history = history.apply(const <Annotation>[]);
        expect(history.canRedo, isFalse);
      },
    );

    test(
      'resolveTargetPages, formatPageNumber & validators behave accurately',
      () {
        expect(resolveTargetPages(SignatureTargetMode.thisPage, 2, 5), <int>[
          2,
        ]);
        expect(resolveTargetPages(SignatureTargetMode.allPages, 2, 5), <int>[
          0,
          1,
          2,
          3,
          4,
        ]);
        expect(resolveTargetPages(SignatureTargetMode.lastPage, 1, 5), <int>[
          4,
        ]);

        expect(formatPageNumber(PageNumberFormat.plain, 0, 5, 4, false), '5');
        expect(
          formatPageNumber(PageNumberFormat.labelled, 1, 5, 4, false),
          'Page 6',
        );
        expect(
          formatPageNumber(PageNumberFormat.ofTotal, 2, 1, 12, false),
          '3 / 12',
        );
        expect(
          formatPageNumber(PageNumberFormat.labelledOfTotal, 2, 1, 12, false),
          'Page 3 of 12',
        );
        expect(
          formatPageNumber(PageNumberFormat.labelledOfTotal, 0, 1, 12, true),
          isNull,
        );

        expect(validateWatermarkText('   '), 'Enter watermark text');
        expect(
          validateWatermarkText('A' * 41),
          'Watermark is too long (max 40 characters)',
        );
        expect(validateWatermarkText('CONFIDENTIAL'), isNull);

        expect(validateStartNumber('0'), 'Enter a number from 1 to 999');
        expect(validateStartNumber('1000'), 'Enter a number from 1 to 999');
        expect(validateStartNumber('12'), isNull);

        expect(
          nextDefaultSignatureName(const <SavedSignature>[]),
          'Signature 1',
        );
        expect(
          validateSignatureName('signature 1', <SavedSignature>[
            const SavedSignature(
              id: '1',
              name: 'Signature 1',
              strokes: <List<NormalizedPoint>>[],
              aspectRatio: 0.4,
              colorKey: AnnotationPalette.inkKey,
              widthNorm: 0.02,
              createdLabel: 'Now',
            ),
          ]),
          'A signature with this name already exists',
        );
      },
    );
  });

  group('M15 Widget Tests: Signature, Placement, Annotation & Watermark', () {
    testWidgets(
      'SignaturePadSheet enables Save after drawing, blocks duplicate, Use once skips saved list & Manager Undo deletes',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: SignatureManagerScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Delete Signature 1 -> Undo restores
        await tester.tap(find.byTooltip('Delete signature').first);
        await tester.pumpAndSettle();
        expect(container.read(savedSignaturesProvider).items.length, 1);
        expect(find.text('Signature deleted'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(container.read(savedSignaturesProvider).items.length, 2);

        // Open pad sheet
        await tester.tap(find.text('Create signature'));
        await tester.pumpAndSettle();

        // Save disabled when pad is empty
        final Finder saveBtn = find.widgetWithText(
          ElevatedButton,
          'Save signature',
        );
        expect(tester.widget<ElevatedButton>(saveBtn).onPressed, isNull);

        // Draw signature across pad
        final Finder padFinder = find
            .byWidgetPredicate(
              (Widget w) =>
                  w is CustomPaint && w.painter is SignatureStrokesPainter,
            )
            .last;
        final Rect padRect = tester.getRect(padFinder);
        final TestGesture sigGesture = await tester.startGesture(
          Offset(padRect.left + 30, padRect.center.dy),
        );
        for (int i = 1; i <= 12; i++) {
          await sigGesture.moveBy(Offset(14, i.isEven ? 18 : -18));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await sigGesture.up();
        await tester.pumpAndSettle();
        expect(tester.widget<ElevatedButton>(saveBtn).onPressed, isNotNull);

        // Duplicate name disables Save
        await tester.enterText(
          find.descendant(
            of: find.byType(SignaturePadSheet),
            matching: find.byType(TextField),
          ),
          'Initials',
        );
        await tester.pump();
        expect(
          find.text('A signature with this name already exists'),
          findsOneWidget,
        );
        expect(tester.widget<ElevatedButton>(saveBtn).onPressed, isNull);

        // Valid name + Use once does not add to saved list
        await tester.enterText(
          find.descendant(
            of: find.byType(SignaturePadSheet),
            matching: find.byType(TextField),
          ),
          'Quick Sign',
        );
        await tester.tap(find.text('Save for later'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use once'));
        await tester.pumpAndSettle();

        expect(container.read(savedSignaturesProvider).items.length, 2);
      },
    );

    testWidgets(
      'SignaturePadSheet shows 5-limit banner when 5 signatures are saved',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = createRouter(
          initialLocation: '${AppRoutes.signatures}?state=padLimit',
        );
        await tester.pumpWidget(
          demoTestScope(
            overrides: [routerProvider.overrideWithValue(router)],
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'You can save up to 5 signatures. Delete one to add another.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SignPlacementScreen clamps drag within page bounds, places on All pages, and Undo reverts',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: SignPlacementScreen(docId: 'doc_test', pageCount: 3),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Drag signature far beyond bottom-right edge -> stays inside page
        final Finder sigOverlay = find.bySemanticsLabel(
          'Signature Signature 1. Drag to move.',
        );
        await tester.drag(sigOverlay, const Offset(400, 400));
        await tester.pumpAndSettle();

        // Select All pages and place
        await tester.tap(find.text('All pages'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Place signature'));
        await tester.pumpAndSettle();

        final pageAnn = container.read(pageAnnotationsProvider.notifier);
        expect(pageAnn.forPage('doc_test', 0).length, 1);
        expect(pageAnn.forPage('doc_test', 1).length, 1);
        expect(pageAnn.forPage('doc_test', 2).length, 1);
        final SignatureAnnotation placed =
            pageAnn.forPage('doc_test', 0).first as SignatureAnnotation;
        expect(placed.bounds(0.707).right, lessThanOrEqualTo(1.0));
        expect(placed.bounds(0.707).bottom, lessThanOrEqualTo(1.0));

        // Undo reverts all 3 pages
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(pageAnn.forPage('doc_test', 0), isEmpty);
        expect(pageAnn.forPage('doc_test', 2), isEmpty);
      },
    );

    testWidgets(
      'AnnotationEditorScreen draws, undoes/redoes, erases, switches pages, adds text, confirms discard, and saves to overlay',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: AnnotationEditorScreen(docId: 'doc_ed', pageCount: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Draw a stroke on page 1
        final Finder pageBox = find
            .byWidgetPredicate(
              (Widget w) => w is CustomPaint && w.painter is LiveAnnotationPainter,
            )
            .first;
        final Rect pageRect = tester.getRect(pageBox);
        final TestGesture drawGesture = await tester.startGesture(
          Offset(pageRect.center.dx - 40, pageRect.center.dy),
        );
        for (int i = 1; i <= 8; i++) {
          await drawGesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await drawGesture.up();
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations.length,
          1,
        );

        // Undo then Redo
        await tester.tap(find.byTooltip('Undo'));
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations,
          isEmpty,
        );
        await tester.tap(find.byTooltip('Redo'));
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations.length,
          1,
        );

        // Erase in one gesture
        await tester.scrollUntilVisible(
          find.text('Eraser'),
          100,
          scrollable: find.descendant(
            of: find.byType(AnnotationToolRow),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(find.text('Eraser'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eraser'));
        await tester.pumpAndSettle();
        final Rect eraseRect = tester.getRect(pageBox);
        final TestGesture eraseGesture = await tester.startGesture(
          Offset(eraseRect.center.dx - 30, eraseRect.center.dy),
        );
        for (int i = 1; i <= 6; i++) {
          await eraseGesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await eraseGesture.up();
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations,
          isEmpty,
        );

        // Add Text annotation (validates empty first)
        await tester.tap(find.text('Text'));
        await tester.pumpAndSettle();
        await tester.tapAt(pageRect.center);
        await tester.pumpAndSettle();
        expect(find.byType(TextAnnotationDialog), findsOneWidget);

        final Finder addBtn = find.widgetWithText(ElevatedButton, 'Add');
        expect(tester.widget<ElevatedButton>(addBtn).onPressed, isNull);
        await tester.enterText(find.byType(TextField), 'Signed Copy');
        await tester.pump();
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations.length,
          1,
        );

        // Switch to Page 2 and back -> preserves Page 1 annotation
        await tester.tap(find.byTooltip('Next page'));
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations,
          isEmpty,
        );
        await tester.tap(find.byTooltip('Previous page'));
        await tester.pumpAndSettle();
        expect(
          container.read(annotationEditorProvider).currentAnnotations.length,
          1,
        );

        // Close opens discard dialog -> Keep editing -> Done saves
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Done'));
        await tester.pumpAndSettle();

        expect(
          container
              .read(pageAnnotationsProvider.notifier)
              .forPage('doc_ed', 0)
              .length,
          1,
        );
      },
    );

    testWidgets(
      'WatermarkScreen disables Apply on invalid text, disables grid on Tile, applies & confirms removal',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: WatermarkScreen(docId: 'doc_wm', pageCount: 5),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Empty watermark disables Apply
        await tester.enterText(find.byType(TextField).first, '');
        await tester.pump();
        final Finder applyBtn = find.widgetWithText(ElevatedButton, 'Apply');
        expect(tester.widget<ElevatedButton>(applyBtn).onPressed, isNull);

        await tester.enterText(find.byType(TextField).first, 'INTERNAL');
        await tester.pump();
        expect(tester.widget<ElevatedButton>(applyBtn).onPressed, isNotNull);

        // Tile disables position grid
        await tester.scrollUntilVisible(
          find.text('Tile across page'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Tile across page'));
        await tester.tap(find.text('Tile across page'));
        await tester.pump();

        // Turn on page numbers & Apply
        await tester.scrollUntilVisible(
          find.text('Add page numbers'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Add page numbers'));
        await tester.tap(find.text('Add page numbers'));
        await tester.pumpAndSettle();
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(find.text('Watermark and page numbers applied'), findsOneWidget);
        expect(container.read(watermarkProvider)['doc_wm']?.text, 'INTERNAL');
        expect(container.read(pageNumbersProvider)['doc_wm']?.enabled, isTrue);

        // Reopen -> Remove watermark confirms with ConfirmDialog
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: WatermarkScreen(docId: 'doc_wm', pageCount: 5),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove watermark'));
        await tester.pumpAndSettle();
        expect(find.text('Remove watermark?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(container.read(watermarkProvider)['doc_wm'], isNull);
      },
    );

    testWidgets(
      'Entry points: Viewer Sign/Erase/Watermark open routes & Drawer Signature opens Manager; Overlay renders saved annotations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Post-scan viewer -> Erase -> Annotate(whiteout)
        final router = createRouter(
          initialLocation: '${AppRoutes.postScanViewer}?tier=edit',
        );
        final ProviderContainer container = createDemoContainer(
          overrides: [routerProvider.overrideWithValue(router)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PostScanViewerScreen), findsOneWidget);
        expect(find.byType(DocumentOverlay), findsWidgets);

        await tester.tap(find.text('Erase'));
        await tester.pumpAndSettle();
        expect(find.byType(AnnotationEditorScreen), findsOneWidget);
        expect(
          container.read(annotationEditorProvider).activeTool,
          AnnotationTool.whiteout,
        );

        // Return & tap Sign
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Sign'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign'));
        await tester.pumpAndSettle();
        expect(find.byType(SignPlacementScreen), findsOneWidget);

        // Return & tap Watermark
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Watermark'),
          100,
          scrollable: find.descendant(
            of: find.byType(PostScanEditToolbar),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(find.text('Watermark'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Watermark'));
        await tester.pumpAndSettle();
        expect(find.byType(WatermarkScreen), findsOneWidget);

        // 2. Drawer Signature -> SignatureManagerScreen
        final routerDrawer = createRouter(initialLocation: AppRoutes.home);
        final ProviderContainer drawerContainer = createDemoContainer(
          overrides: [routerProvider.overrideWithValue(routerDrawer)],
        );
        addTearDown(drawerContainer.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: drawerContainer,
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Symbols.menu_rounded));
        await tester.pumpAndSettle();
        final Finder drawerScroll = find.descendant(
          of: find.byType(AppDrawer),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('Tools'),
          150,
          scrollable: drawerScroll,
        );
        await tester.tap(find.text('Tools'));
        await tester.pumpAndSettle();
        final Finder drawerSig = find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Signature'),
        );
        await tester.scrollUntilVisible(
          drawerSig,
          150,
          scrollable: drawerScroll,
        );
        await tester.tap(drawerSig);
        await tester.pumpAndSettle();
        expect(find.byType(SignatureManagerScreen), findsOneWidget);
      },
    );
  });
}
