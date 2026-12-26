import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/widgets/brand/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import '../helpers/test_app_helper.dart';

class _GoldenThemeModeNotifier extends ThemeModeNotifier {
  _GoldenThemeModeNotifier(this._mode);
  final ThemeMode _mode;

  @override
  ThemeMode build() => _mode;
}

class _GoldenCase {
  const _GoldenCase(this.id, this.route, {this.themeMode = ThemeMode.light});

  final String id;
  final String route;
  final ThemeMode themeMode;
}

const List<_GoldenCase> _kGoldenCases = <_GoldenCase>[
  // 40 Light key screens (360x800, 1.0 DPR)
  _GoldenCase('01_home_list', AppRoutes.home),
  _GoldenCase('02_home_grid', '${AppRoutes.home}?mode=grid'),
  _GoldenCase('03_home_empty', AppRoutes.homeEmpty),
  _GoldenCase('04_camera_document', '${AppRoutes.camera}?mode=document'),
  _GoldenCase('05_camera_qr', '${AppRoutes.camera}?mode=qrScanner'),
  _GoldenCase('06_adjust_crop', AppRoutes.adjust),
  _GoldenCase('07_review_scan', AppRoutes.reviewScan),
  _GoldenCase('08_arrange_pages', AppRoutes.arrangePages),
  _GoldenCase('09_post_scan_viewer', AppRoutes.postScanViewer),
  _GoldenCase('10_saved_viewer', AppRoutes.savedViewer),
  _GoldenCase('11_page_manager', AppRoutes.pageManager),
  _GoldenCase('12_pdf_viewer', AppRoutes.pdfViewer),
  _GoldenCase('13_ocr_result', AppRoutes.ocrResult),
  _GoldenCase('14_trash_list', AppRoutes.trash),
  _GoldenCase('15_trash_empty', '${AppRoutes.trash}?state=empty'),
  _GoldenCase('16_settings', AppRoutes.settings),
  _GoldenCase('17_premium', AppRoutes.premium),
  _GoldenCase('18_splash', '${AppRoutes.splash}?auto=false'),
  _GoldenCase('19_onboarding', '${AppRoutes.onboarding}?page=1'),
  _GoldenCase('20_permissions', AppRoutes.permissions),
  _GoldenCase('21_sign_in', AppRoutes.signIn),
  _GoldenCase('22_search_empty', AppRoutes.search),
  _GoldenCase('23_search_results', '${AppRoutes.search}?state=results&q=invoice'),
  _GoldenCase('24_folder_detail', '/folders/folder_client_files'),
  _GoldenCase('25_home_selecting', '${AppRoutes.home}?state=selecting'),
  _GoldenCase('26_export_pdf', '${AppRoutes.export}?format=pdf'),
  _GoldenCase('27_backup_ready', '${AppRoutes.backup}?state=ready'),
  _GoldenCase('28_ocr_languages', AppRoutes.ocrLanguages),
  _GoldenCase('29_themes_light', AppRoutes.themes),
  _GoldenCase('30_qr_history', AppRoutes.qrHistory),
  _GoldenCase('31_signatures', AppRoutes.signatures),
  _GoldenCase('32_annotate_pen', '${AppRoutes.annotate}?state=pen'),
  _GoldenCase('33_watermark', AppRoutes.watermark),
  _GoldenCase('34_pdf_tools_hub', AppRoutes.pdfToolsHub),
  _GoldenCase('35_merge_pdf', '${AppRoutes.mergePdf}?state=valid3'),
  _GoldenCase('36_manage_tags', AppRoutes.manageTags),
  _GoldenCase('37_favourites', AppRoutes.favourites),
  _GoldenCase('38_app_lock_settings', AppRoutes.appLockSettings),
  _GoldenCase('39_local_backup', AppRoutes.localBackup),
  _GoldenCase('40_import_export', AppRoutes.importExport),

  // 8 Dark key screens (360x800, 1.0 DPR)
  _GoldenCase('41_dark_home', AppRoutes.home, themeMode: ThemeMode.dark),
  _GoldenCase('42_dark_settings', AppRoutes.settings, themeMode: ThemeMode.dark),
  _GoldenCase('43_dark_trash', AppRoutes.trash, themeMode: ThemeMode.dark),
  _GoldenCase('44_dark_premium', AppRoutes.premium, themeMode: ThemeMode.dark),
  _GoldenCase('45_dark_pdf_viewer', AppRoutes.pdfViewer, themeMode: ThemeMode.dark),
  _GoldenCase(
    '46_dark_amoled_rose',
    '${AppRoutes.themes}?mode=dark&preset=rose&amoled=true',
    themeMode: ThemeMode.dark,
  ),
  _GoldenCase('47_dark_local_backup', AppRoutes.localBackup, themeMode: ThemeMode.dark),
  _GoldenCase('48_dark_storage', AppRoutes.storage, themeMode: ThemeMode.dark),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M20 A8 Layout Goldens (40 light + 8 dark @ 360x800)', () {
    for (final _GoldenCase item in _kGoldenCases) {
      testWidgets('Golden: ${item.id}', (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = createRouter(initialLocation: item.route);
        final ProviderContainer container = createDemoContainer(
          overrides: [
            themeModeProvider.overrideWith(
              () => _GoldenThemeModeNotifier(item.themeMode),
            ),
            routerProvider.overrideWithValue(router),
          ],
        );
        addTearDown(container.dispose);
        await tester.runAsync(warmUpAppLogo);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: const TextScaler.linear(1.0),
                platformBrightness: item.themeMode == ThemeMode.dark
                    ? Brightness.dark
                    : Brightness.light,
              ),
              child: const DocScannerApp(),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 200));

        await expectLater(
          find.byType(DocScannerApp),
          matchesGoldenFile('pngs/${item.id}.png'),
        );
      });
    }
  });
}
