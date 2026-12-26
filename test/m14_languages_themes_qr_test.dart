import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/theme/app_colors.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/theme/theme_presets.dart';
import 'package:docscanner/features/document_viewer/presentation/screens/saved_document_viewer_screen.dart';
import 'package:docscanner/features/document_viewer/presentation/widgets/post_scan_canvas.dart';
import 'package:docscanner/features/pdf_tools/presentation/screens/pdf_viewer_screen.dart';
import 'package:docscanner/features/pdf_tools/presentation/widgets/pdf_top_bar.dart';
import 'package:docscanner/features/camera/application/camera_mode.dart';
import 'package:docscanner/features/camera/application/camera_mode_provider.dart';
import 'package:docscanner/features/drawer/presentation/widgets/app_drawer.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/ocr/presentation/screens/ocr_result_screen.dart';
import 'package:docscanner/dev/fixtures/demo_ocr_fixtures.dart';
import 'package:docscanner/features/ocr_languages/application/ocr_language_providers.dart';
import 'package:docscanner/features/ocr_languages/data/mock_language_catalog.dart';
import 'package:docscanner/features/ocr_languages/domain/language_rules.dart';
import 'package:docscanner/features/ocr_languages/domain/language_search.dart';
import 'package:docscanner/features/ocr_languages/domain/ocr_language.dart';
import 'package:docscanner/features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart';
import 'package:docscanner/features/ocr_languages/presentation/sheets/language_picker_sheet.dart';
import 'package:docscanner/features/premium/presentation/screens/premium_screen.dart';
import 'package:docscanner/features/qr/application/qr_history_provider.dart';
import 'package:docscanner/features/qr/domain/qr_generator.dart';
import 'package:docscanner/features/qr/domain/qr_payload.dart';
import 'package:docscanner/features/qr/presentation/screens/qr_generator_screen.dart';
import 'package:docscanner/features/qr/presentation/screens/qr_history_screen.dart';
import 'package:docscanner/features/qr/presentation/sheets/qr_result_sheet.dart';
import 'package:docscanner/features/system_states/application/network_providers.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/application/settings_store_providers.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/themes/application/theme_providers.dart';
import 'package:docscanner/features/themes/presentation/screens/themes_screen.dart';
import 'package:docscanner/core/widgets/buttons/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_app_helper.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';

class _UnlockedProNotifier extends IsPremiumNotifier {
  @override
  bool build() => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('M14 Pure Unit Tests: OCR Languages', () {
    test('filterLanguages searches native and English names', () {
      expect(filterLanguages(mockLanguageCatalog, '').length, 16);
      final List<OcrLanguage> nativeHit = filterLanguages(
        mockLanguageCatalog,
        'हिन्दी',
      );
      expect(nativeHit.map((OcrLanguage l) => l.code), <String>['hi']);

      final List<OcrLanguage> englishHit = filterLanguages(
        mockLanguageCatalog,
        '  gujarati ',
      );
      expect(englishHit.map((OcrLanguage l) => l.code), <String>['gu']);
    });

    test('LanguageRules enforces bundled, default delete & storage sum', () {
      final OcrLanguage en = mockLanguageCatalog.firstWhere(
        (OcrLanguage l) => l.code == 'en',
      );
      final List<OcrLanguage> demoCatalog = const DemoOcrLanguageRepository()
          .initialCatalog();
      final OcrLanguage hi = demoCatalog.firstWhere(
        (OcrLanguage l) => l.code == 'hi',
      );

      expect(LanguageRules.canDelete(en, 'hi'), isFalse);
      expect(LanguageRules.canDelete(hi, 'hi'), isFalse);
      expect(LanguageRules.canDelete(hi, 'en'), isTrue);
      expect(LanguageRules.storageUsedMb(mockLanguageCatalog), 0);
      expect(LanguageRules.storageUsedMb(demoCatalog), 28);
    });

    test(
      'OcrLanguagesNotifier download, cancel, error/retry, and Wi-Fi gate',
      () async {
        final ProviderContainer container = createDemoContainer(
          overrides: [
            ocrDownloadStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 5),
            ),
          ],
        );
        addTearDown(container.dispose);

        final OcrLanguagesController notifier = container.read(
          ocrLanguagesProvider.notifier,
        );

        // Start download and cancel mid-way
        expect(notifier.download('gu'), DownloadAttemptResult.started);
        expect(
          container
              .read(ocrLanguagesProvider)
              .firstWhere((OcrLanguage l) => l.code == 'gu')
              .status,
          LanguageStatus.downloading,
        );
        notifier.cancel('gu');
        expect(
          container
              .read(ocrLanguagesProvider)
              .firstWhere((OcrLanguage l) => l.code == 'gu')
              .status,
          LanguageStatus.notDownloaded,
        );

        // Complete simulated download
        expect(notifier.download('gu'), DownloadAttemptResult.started);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(
          container
              .read(ocrLanguagesProvider)
              .firstWhere((OcrLanguage l) => l.code == 'gu')
              .status,
          LanguageStatus.downloaded,
        );

        // Force error and retry
        notifier.setForcedFailCode('ja');
        expect(notifier.download('ja'), DownloadAttemptResult.started);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(
          container
              .read(ocrLanguagesProvider)
              .firstWhere((OcrLanguage l) => l.code == 'ja')
              .status,
          LanguageStatus.failed,
        );
        expect(notifier.retry('ja'), DownloadAttemptResult.started);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(
          container
              .read(ocrLanguagesProvider)
              .firstWhere((OcrLanguage l) => l.code == 'ja')
              .status,
          LanguageStatus.downloaded,
        );

        // Wi-Fi gate blocks on mobile data unless bypassWifiOnly == true
        final ProviderContainer gatedContainer = createDemoContainer(
          overrides: [
            isMobileDataProvider.overrideWith(AlwaysMobileDataNotifier.new),
            ocrDownloadStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 5),
            ),
          ],
        );
        addTearDown(gatedContainer.dispose);
        final OcrLanguagesController gated = gatedContainer.read(
          ocrLanguagesProvider.notifier,
        );
        expect(
          gated.download('ta'),
          DownloadAttemptResult.needsMobileDataConfirm,
        );
        expect(
          gated.download('ta', bypassWifiOnly: true),
          DownloadAttemptResult.started,
        );
        gated.cancel('ta');
      },
    );
  });

  group('M14 Pure Unit Tests: QR Parser, Generator & History', () {
    test(
      'parseQrPayload parses URLs, Wi-Fi (escaped), vCard, Text, and 4000-cap',
      () {
        final QrPayload https = parseQrPayload('https://docscanner.app/test');
        expect(https, isA<UrlPayload>());
        expect((https as UrlPayload).isSecure, isTrue);

        final QrPayload www = parseQrPayload('www.example.com/path');
        expect(www, isA<UrlPayload>());
        expect((www as UrlPayload).url, 'https://www.example.com/path');

        final QrPayload http = parseQrPayload('http://insecure.local');
        expect((http as UrlPayload).isSecure, isFalse);

        final QrPayload wifi = parseQrPayload(
          r'WIFI:T:WPA;S:Studio\;5G;P:Pass\:123\\!;H:true;;',
        );
        expect(wifi, isA<WifiPayload>());
        final WifiPayload w = wifi as WifiPayload;
        expect(w.ssid, 'Studio;5G');
        expect(w.password, r'Pass:123\!');
        expect(w.security, WifiSecurity.wpa);
        expect(w.hidden, isTrue);

        final QrPayload vcard = parseQrPayload(
          'BEGIN:VCARD\nN:Doe;Jane;;;\nORG:Acme Corp\nTEL:+15551234\nEMAIL:jane@acme.co\nEND:VCARD',
        );
        expect(vcard, isA<ContactPayload>());
        final ContactPayload c = vcard as ContactPayload;
        expect(c.name, 'Jane Doe');
        expect(c.organisation, 'Acme Corp');
        expect(c.phones, <String>['+15551234']);
        expect(c.emails, <String>['jane@acme.co']);

        final String longRaw = 'a' * 4100;
        final QrPayload truncated = parseQrPayload(longRaw);
        expect(truncated.isTruncated, isTrue);
        expect(truncated.raw.length, kMaxQrPayloadLength);

        final QrPayload malformedWifi = parseQrPayload('WIFI:T:WPA;S:;P:123;;');
        expect(malformedWifi, isA<TextPayload>());
      },
    );

    test('QR generator validators and builders round-trip cleanly', () {
      expect(validateQrText('   '), isNotNull);
      expect(validateQrText('a' * 1001), isNotNull);
      expect(validateQrText('Hello'), isNull);

      expect(validateQrUrl('bad url with space'), isNotNull);
      expect(validateQrUrl('docscanner.app'), isNull);
      expect(buildUrlPayload('docscanner.app'), 'https://docscanner.app');

      expect(validateWifiSsid(''), isNotNull);
      expect(validateWifiSsid('a' * 33), isNotNull);
      expect(validateWifiPassword('1234567', WifiGenSecurity.wpa), isNotNull);
      expect(validateWifiPassword('12345678', WifiGenSecurity.wpa), isNull);
      expect(validateWifiPassword('1234', WifiGenSecurity.wep), isNotNull);
      expect(validateWifiPassword('12345', WifiGenSecurity.wep), isNull);
      expect(validateWifiPassword('', WifiGenSecurity.open), isNull);

      final String wifiPayload = buildWifiPayload(
        ssid: 'A;B',
        password: 'C:D',
        security: WifiGenSecurity.wpa,
      );
      final WifiPayload parsedWifi = parseQrPayload(wifiPayload) as WifiPayload;
      expect(parsedWifi.ssid, 'A;B');
      expect(parsedWifi.password, 'C:D');

      expect(validateContactName(' '), isNotNull);
      expect(validateContactReachability(phone: '', email: ''), isNotNull);
      expect(validateContactReachability(phone: '123', email: ''), isNotNull);
      expect(
        validateContactReachability(phone: '+1 415 555 0198', email: ''),
        isNull,
      );
      final String card = buildContactPayload(
        name: 'Sam',
        phone: '+1 415 555 0198',
      );
      expect((parseQrPayload(card) as ContactPayload).name, 'Sam');
    });

    test(
      'QrHistoryNotifier dedupes consecutive scans, caps 100, and supports Undo',
      () {
        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        final QrHistoryNotifier notifier = container.read(
          qrHistoryProvider.notifier,
        );
        final int initialLen = container.read(qrHistoryProvider).entries.length;
        expect(initialLen, 6);

        notifier.add('https://example.com');
        expect(container.read(qrHistoryProvider).entries.length, 7);
        // Consecutive duplicate ignored
        notifier.add('https://example.com');
        expect(container.read(qrHistoryProvider).entries.length, 7);

        // Delete + Undo
        final String firstId = container
            .read(qrHistoryProvider)
            .entries
            .first
            .id;
        notifier.delete(firstId);
        expect(container.read(qrHistoryProvider).entries.length, 6);
        notifier.undo();
        expect(container.read(qrHistoryProvider).entries.length, 7);

        // Clear all + Undo
        notifier.clearAll();
        expect(container.read(qrHistoryProvider).isEmpty, isTrue);
        notifier.undo();
        expect(container.read(qrHistoryProvider).entries.length, 7);

        // Cap at 100
        for (int i = 0; i < 110; i++) {
          notifier.add('Item $i');
        }
        expect(
          container.read(qrHistoryProvider).entries.length,
          QrHistoryNotifier.maxEntries,
        );
      },
    );
  });

  group('M14 Widget & Integration Tests', () {
    testWidgets(
      'OCR default language stays synced between Picker and Settings',
      (WidgetTester tester) async {
        final ProviderContainer container = createDemoContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: OcrResultScreen()),
          ),
        );
        await tester.pump();
        expect(find.text('English'), findsOneWidget);

        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.byType(LanguagePickerSheet), findsOneWidget);

        await tester.tap(find.text('Hindi'));
        await tester.pumpAndSettle();

        expect(container.read(ocrDefaultLanguageProvider), 'hi');
        expect(find.text('Hindi'), findsOneWidget);
        expect(
          container.read(selectedOcrLanguageProvider).englishName,
          'Hindi',
        );
      },
    );

    testWidgets(
      'OCR Manager tabs update counts and Delete dialog removes non-default language',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          demoTestScope(
            child: const MaterialApp(home: OcrLanguageManagerScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Downloaded (3)'), findsOneWidget);
        expect(find.text('Available (13)'), findsOneWidget);

        await tester.tap(find.byTooltip('Delete Hindi'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Hindi?'), findsOneWidget);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Downloaded (2)'), findsOneWidget);
        expect(find.text('Available (14)'), findsOneWidget);
      },
    );

    testWidgets('a saved Blue theme loads as Black and is no longer offered', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final router = createRouter(initialLocation: AppRoutes.themes);
      await tester.pumpWidget(
        demoTestScope(
          overrides: [
            routerProvider.overrideWithValue(router),
            effectiveInitialSettingsProvider.overrideWithValue(
              const <String, String>{'app.accent_preset': 'indigo'},
            ),
          ],
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel(RegExp('^Black, Free theme, currently active')),
        findsOneWidget,
      );
      expect(AccentPresets.all.map((AccentPreset p) => p.name), <String>[
        'Black',
        'Ocean',
        'Emerald',
        'Sunset',
        'Teal',
        'Rose',
      ]);
      expect(
        AccentPresets.all
            .where((AccentPreset p) => !p.isPremium)
            .map((AccentPreset p) => p.name),
        <String>['Black', 'Ocean'],
      );
      expect(find.text('Blue'), findsNothing);
      handle.dispose();
    });

    testWidgets(
      'ThemesScreen gates Pro preset for free users and applies Ocean + Dark AMOLED for Pro',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Free user tapping Rose -> Apply opens Paywall
        final router = createRouter(initialLocation: AppRoutes.themes);
        await tester.pumpWidget(
          demoTestScope(
            overrides: [routerProvider.overrideWithValue(router)],
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Rose'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Rose'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rose'));
        await tester.pump();
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(find.byType(PremiumScreen), findsOneWidget);

        // 2. Pro user applies Rose + Dark + AMOLED and updates whole DocScannerApp theme
        final routerPro = createRouter(initialLocation: AppRoutes.themes);
        final ProviderContainer proContainer = createDemoContainer(
          overrides: [
            isPremiumProvider.overrideWith(_UnlockedProNotifier.new),
            routerProvider.overrideWithValue(routerPro),
          ],
        );
        addTearDown(proContainer.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: proContainer,
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(proContainer.read(themeModeProvider), ThemeMode.dark);
        expect(
          proContainer.read(settingsProvider).themeChoice,
          ThemeChoice.dark,
        );

        await tester.scrollUntilVisible(
          find.text('Rose'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Rose'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rose'));
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('AMOLED pure black'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Saves battery on OLED screens'), findsOneWidget);
        await tester.ensureVisible(find.text('AMOLED pure black'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('AMOLED pure black'));
        await tester.pump();
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(proContainer.read(accentPresetProvider).id, AccentPresetId.rose);
        expect(proContainer.read(amoledProvider), isTrue);
        final ThemeData appliedTheme = Theme.of(
          tester.element(find.byType(ThemesScreen)),
        );
        expect(appliedTheme.scaffoldBackgroundColor, AppColors.amoledCanvas);
        expect(
          appliedTheme.colorScheme.primary,
          AccentPresets.rose.primaryDark,
        );
      },
    );

    testWidgets('QR Generator validates URL & saves valid QR into history', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = createDemoContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: QrGeneratorScreen(initialType: QrGenerateType.url),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder saveBtn = find.widgetWithText(SecondaryButton, 'Save image');
      expect(tester.widget<SecondaryButton>(saveBtn).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'bad url');
      await tester.pump();
      expect(find.text('URL cannot contain spaces'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'docscanner.app/hello');
      await tester.pump();
      await tester.tap(find.text('Save image'));
      await tester.pumpAndSettle();

      expect(
        container.read(qrHistoryProvider).entries.first.rawPayload,
        'https://docscanner.app/hello',
      );
      expect(
        container.read(qrHistoryProvider).entries.first.isGenerated,
        isTrue,
      );
    });

    testWidgets(
      'QR History swipe deletes with Undo and Clear all empties list',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          demoTestScope(child: const MaterialApp(home: QrHistoryScreen())),
        );
        await tester.pumpAndSettle();

        expect(find.text('Craftline_5G'), findsOneWidget);
        await tester.drag(find.text('Craftline_5G'), const Offset(-500, 0));
        await tester.pumpAndSettle();
        expect(find.text('Craftline_5G'), findsNothing);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('Craftline_5G'), findsOneWidget);

        await tester.tap(find.text('Clear all'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();
        expect(find.text('No scans yet'), findsOneWidget);
      },
    );

    testWidgets(
      'Drawer QR entries and Camera QR Auto Detect open result sheet & history',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = createRouter(initialLocation: AppRoutes.home);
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

        // Open drawer -> Tools -> QR Scanner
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
        final Finder drawerQr = find.descendant(
          of: find.byType(Drawer),
          matching: find.text('QR Scanner'),
        );
        await tester.scrollUntilVisible(
          drawerQr,
          150,
          scrollable: drawerScroll,
        );
        await tester.tap(drawerQr);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 200));

        expect(container.read(cameraModeProvider), CameraMode.qrScanner);

        // Tap Auto Detect -> logs entry and opens QrResultSheet
        await tester.tap(find.text('Auto Detect'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(QrResultSheet), findsOneWidget);
        expect(container.read(qrHistoryProvider).entries.length, 7);

        // Close sheet and tap + -> Scan History
        Navigator.of(tester.element(find.byType(QrResultSheet))).pop();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byTooltip('Scan History'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(QrHistoryScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Dark AMOLED regression: SavedDocumentViewer and PdfTopBar keep dark canvas, light title & SafeArea',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          demoTestScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(AccentPresets.graphite, amoled: true),
              home: const SavedDocumentViewerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Text titleWidget = tester.widget<Text>(
          find.text('Doc Scanner 10 Oct 2026 7-52 pm'),
        );
        expect(titleWidget.style?.color, AppColors.darkTextPrimary);

        final Container canvasContainer = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(PostScanCanvas),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(canvasContainer.color, AppColors.amoledCanvas);

        await tester.pumpWidget(
          demoTestScope(
            child: MaterialApp(
              theme: AppTheme.darkFor(AccentPresets.graphite, amoled: true),
              home: const PdfViewerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(PdfTopBar),
            matching: find.byType(SafeArea),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
