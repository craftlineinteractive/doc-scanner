import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dev/ui_gallery/components_page.dart';
import '../dev/ui_gallery/ui_gallery_screen.dart';
import '../features/annotation/application/annotation_editor_provider.dart';
import '../features/annotation/application/page_annotations_provider.dart';
import '../features/annotation/data/mock_annotations.dart';
import '../features/annotation/domain/annotation.dart';
import '../features/annotation/domain/annotation_repository.dart';
import '../features/annotation/presentation/screens/annotation_editor_screen.dart';
import '../features/camera/presentation/screens/camera_screen.dart';
import '../features/backup/presentation/screens/backup_sync_screen.dart';
import '../features/drawer/application/drawer_providers.dart';
import '../features/drawer/presentation/screens/drawer_preview_screen.dart';
import '../features/document_viewer/presentation/screens/post_scan_viewer_screen.dart';
import '../features/document_viewer/presentation/screens/saved_document_viewer_screen.dart';
import '../features/ocr/presentation/screens/ocr_result_screen.dart';
import '../features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart';
import '../features/pdf_tools/domain/compression_estimator.dart';
import '../features/pdf_tools/presentation/screens/compress_pdf_screen.dart';
import '../features/pdf_tools/presentation/screens/images_to_pdf_screen.dart';
import '../features/pdf_tools/presentation/screens/merge_pdf_screen.dart';
import '../features/pdf_tools/presentation/screens/page_size_screen.dart';
import '../features/pdf_tools/presentation/screens/pdf_tool_gallery_host.dart';
import '../features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart';
import '../features/pdf_tools/presentation/screens/pdf_viewer_screen.dart';
import '../features/pdf_tools/presentation/screens/rotate_delete_pages_screen.dart';
import '../features/pdf_tools/presentation/screens/split_pdf_screen.dart';
import '../features/pdf_tools/presentation/screens/text_to_pdf_screen.dart';
import '../features/document_viewer/presentation/screens/page_manager_screen.dart';
import '../features/export/application/export_options_provider.dart';
import '../features/export/domain/export_format.dart';
import '../features/export/presentation/screens/export_host_screen.dart';
import '../features/export/presentation/screens/export_success_screen.dart';
import '../features/home/application/home_providers.dart';
import '../features/folders/presentation/screens/folder_detail_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/library/presentation/screens/all_documents_screen.dart';
import '../features/library/presentation/screens/favourites_screen.dart';
import '../features/tags/application/tags_store.dart';
import '../features/tags/domain/tag.dart';
import '../features/tags/presentation/screens/manage_tags_screen.dart';
import '../features/settings/application/settings_provider.dart';
import '../features/settings/application/settings_sub_providers.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/email_rules.dart';
import '../features/settings/presentation/screens/app_language_screen.dart';
import '../features/settings/presentation/screens/pdf_settings_screen.dart';
import '../features/settings/presentation/screens/saved_emails_screen.dart';
import '../features/scan_review/presentation/screens/adjust_screen.dart';
import '../features/scan_review/presentation/screens/arrange_pages_screen.dart';
import '../features/scan_review/presentation/screens/review_scan_screen.dart';
import '../features/premium/presentation/screens/premium_screen.dart';
import '../features/auth/presentation/screens/sign_in_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/onboarding/presentation/screens/permissions_screen.dart';
import '../features/onboarding/presentation/screens/splash_screen.dart';
import '../features/search/presentation/screens/search_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/signature/application/saved_signatures_provider.dart';
import '../features/signature/data/mock_signatures.dart';
import '../features/signature/domain/saved_signature.dart';
import '../features/signature/presentation/screens/sign_placement_screen.dart';
import '../features/signature/presentation/screens/signature_manager_screen.dart';
import '../features/watermark/presentation/screens/watermark_screen.dart';
import '../features/qr/application/qr_history_provider.dart';
import '../features/qr/data/mock_qr_history.dart';
import '../features/qr/domain/qr_generator.dart';
import '../features/qr/presentation/screens/qr_generator_screen.dart';
import '../features/qr/presentation/screens/qr_history_screen.dart';
import '../features/themes/application/theme_providers.dart';
import '../features/themes/presentation/screens/themes_screen.dart';
import '../features/trash/presentation/screens/trash_screen.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_presets.dart';
import 'app.dart';
import 'routes.dart';

/// Provider for application GoRouter instance.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  return createRouter();
});

/// Factory function to construct GoRouter configuration.
GoRouter createRouter({String? initialLocation}) {
  return GoRouter(
    initialLocation:
        initialLocation ?? (kDebugMode ? AppRoutes.gallery : AppRoutes.splash),
    redirect: (BuildContext context, GoRouterState state) {
      final Uri uri = state.uri;
      if (uri.scheme == 'docscanner') {
        final String rawPath = uri.host.isNotEmpty
            ? '/${uri.host}${uri.path}'
            : (uri.path.isEmpty
                  ? '/'
                  : (uri.path.startsWith('/') ? uri.path : '/${uri.path}'));
        final String query = uri.hasQuery ? '?${uri.query}' : '';
        if (rawPath == AppRoutes.pageManagerShort) {
          return '${AppRoutes.pageManager}$query';
        }
        return '$rawPath$query';
      }
      return null;
    },
    routes: <RouteBase>[
      // Root redirect
      GoRoute(
        path: '/',
        redirect: (context, state) =>
            kDebugMode ? AppRoutes.gallery : AppRoutes.splash,
      ),

      // Dev routes
      GoRoute(
        path: AppRoutes.gallery,
        builder: (context, state) => const UiGalleryScreen(),
      ),
      GoRoute(
        path: AppRoutes.components,
        builder: (context, state) => const ComponentsPage(),
      ),

      // 01 Home
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) {
          final String? mode = state.uri.queryParameters['mode'];
          final bool showOverflow =
              state.uri.queryParameters['overflow'] == 'true';
          final bool importExpanded =
              state.uri.queryParameters['importExpanded'] == 'true';
          final bool showAddSheet =
              state.uri.queryParameters['addSheet'] == 'true';
          final String? st = state.uri.queryParameters['state'];
          final bool? tagsParam = state.uri.queryParameters['tags'] == 'true'
              ? true
              : (state.uri.queryParameters['tags'] == 'false' ? false : null);
          final bool? favsParam = state.uri.queryParameters['favs'] == 'true'
              ? true
              : (state.uri.queryParameters['favs'] == 'false' ? false : null);
          final bool? toolsParam = state.uri.queryParameters['tools'] == 'false'
              ? false
              : (state.uri.queryParameters['tools'] == 'true' ? true : null);
          final bool? recentParam =
              state.uri.queryParameters['recent'] == 'false'
              ? false
              : (state.uri.queryParameters['recent'] == 'true' ? true : null);
          final int? limitParam = int.tryParse(
            state.uri.queryParameters['limit'] ?? '',
          );
          final String? filterTag = state.uri.queryParameters['filterTag'];
          final bool hasSettingsOverride =
              tagsParam != null ||
              favsParam != null ||
              toolsParam != null ||
              recentParam != null ||
              limitParam != null;

          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              if (mode == 'grid')
                homeViewModeProvider.overrideWith(GridHomeViewModeNotifier.new),
              if (hasSettingsOverride)
                settingsProvider.overrideWith(
                  () => _GallerySettingsNotifier(
                    AppSettings.defaults().copyWith(
                      tags: tagsParam,
                      favouriteDocuments: favsParam,
                      toolsShortcut: toolsParam,
                      recentDocuments: recentParam,
                      recentOnHomeCount: limitParam,
                    ),
                  ),
                ),
              if (filterTag != null)
                homeTagFilterProvider.overrideWith(
                  () => _GalleryTagFilterNotifier(filterTag),
                ),
            ],
            child: HomeScreen(
              initialShowOverflowMenu: showOverflow,
              initialShowImportExpanded: importExpanded,
              initialShowAddSheet: showAddSheet,
              initialState: st,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.homeEmpty,
        builder: (context, state) => ProviderScope(
          key: ValueKey<String>(state.uri.toString()),
          overrides: [
            homeRepositoryProvider.overrideWith(
              EmptyHomeRepositoryNotifier.new,
            ),
          ],
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.folderDetail,
        builder: (context, state) {
          final String id = state.pathParameters['id'] ?? 'folder_client_files';
          final String? st = state.uri.queryParameters['state'];
          final String? view = state.uri.queryParameters['view'];
          final Widget screen = FolderDetailScreen(
            folderId: id,
            initialState: st,
          );
          if (view == 'grid') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                homeViewModeProvider.overrideWith(GridHomeViewModeNotifier.new),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),
      GoRoute(
        path: AppRoutes.drawerSignedIn,
        builder: (context, state) => const DrawerPreviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.drawerSignedOut,
        builder: (context, state) =>
            const DrawerPreviewScreen(initialSignedOut: true),
      ),
      GoRoute(
        path: AppRoutes.drawerToolsOther,
        builder: (context, state) => const DrawerPreviewScreen(
          initialToolsExpanded: true,
          initialOtherExpanded: true,
        ),
      ),

      // 03 Camera
      GoRoute(
        path: AppRoutes.camera,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          final panel = state.uri.queryParameters['panel'];
          final dialog = state.uri.queryParameters['dialog'];
          final flash = state.uri.queryParameters['flash'];
          final qr = state.uri.queryParameters['qr'];
          return CameraScreen(
            initialMode: mode,
            initialPanel: panel,
            initialDialog: dialog,
            initialFlash: flash,
            initialQrType: qr,
          );
        },
      ),

      // 04 Scan Review
      GoRoute(
        path: AppRoutes.adjust,
        builder: (context, state) {
          final sheet = state.uri.queryParameters['sheet'];
          final dialog = state.uri.queryParameters['dialog'];
          final drag = state.uri.queryParameters['drag'];
          return AdjustScreen(
            initialSheet: sheet,
            initialDialog: dialog,
            initialDrag: drag,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.adjustShort,
        builder: (context, state) {
          final sheet = state.uri.queryParameters['sheet'];
          final dialog = state.uri.queryParameters['dialog'];
          final drag = state.uri.queryParameters['drag'];
          return AdjustScreen(
            initialSheet: sheet,
            initialDialog: dialog,
            initialDrag: drag,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reviewScan,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          final dialog = state.uri.queryParameters['dialog'];
          return ReviewScanScreen(initialMode: mode, initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.reviewScanShort,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          final dialog = state.uri.queryParameters['dialog'];
          return ReviewScanScreen(initialMode: mode, initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.arrangePages,
        builder: (context, state) => const ArrangePagesScreen(),
      ),
      GoRoute(
        path: AppRoutes.arrangePagesShort,
        builder: (context, state) => const ArrangePagesScreen(),
      ),

      // 05 Document Viewer
      GoRoute(
        path: AppRoutes.postScanViewer,
        builder: (context, state) {
          final String docId =
              state.uri.queryParameters['id'] ?? 'doc_post_scan';
          final String? tier = state.uri.queryParameters['tier'];
          final String? panel = state.uri.queryParameters['panel'];
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '0') ?? 0;
          return PostScanViewerScreen(
            initialDocId: docId,
            initialTier: tier,
            initialPanel: panel,
            initialPageIndex: page,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.savedViewer,
        builder: (context, state) {
          final String docId = state.uri.queryParameters['id'] ?? 'doc_saved_5';
          final int? frame = int.tryParse(
            state.uri.queryParameters['frame'] ?? '',
          );
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '0') ?? 0;
          final bool showOverlay =
              state.uri.queryParameters['overlay'] == 'true';
          final Widget screen = SavedDocumentViewerScreen(
            initialDocId: docId,
            initialFrame: frame,
            initialPageIndex: page,
          );
          if (showOverlay) {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                annotationRepositoryProvider.overrideWithValue(
                  InMemoryAnnotationRepository(
                    initial: <String, Map<int, List<Annotation>>>{
                      docId: <int, List<Annotation>>{
                        page: MockAnnotations.viewerOverlayPreview,
                      },
                    },
                  ),
                ),
                pageAnnotationsProvider.overrideWith(
                  PageAnnotationsNotifier.new,
                ),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),
      GoRoute(
        path: AppRoutes.pageManager,
        builder: (context, state) {
          final String docId = state.uri.queryParameters['id'] ?? 'doc_multi_4';
          final String st = state.uri.queryParameters['state'] ?? 'grid';
          final String q = state.uri.queryParameters['q'] ?? 'Invoice';
          return PageManagerScreen(
            initialDocId: docId,
            initialState: st,
            initialQuery: q,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pageManagerShort,
        redirect: (context, state) =>
            '${AppRoutes.pageManager}?${state.uri.query}',
      ),

      // 06 PDF Tools
      GoRoute(
        path: AppRoutes.pdfViewer,
        builder: (context, state) {
          final String st = state.uri.queryParameters['state'] ?? 'default';
          final String q = state.uri.queryParameters['q'] ?? 'Financial';
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '0') ?? 0;
          final String? title = state.uri.queryParameters['title'];
          return PdfViewerScreen(
            initialState: st,
            initialQuery: q,
            initialPage: page,
            title: title,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pdfToolsHub,
        builder: (context, state) {
          final String? gallery = state.uri.queryParameters['gallery'];
          if (gallery != null && gallery.isNotEmpty) {
            return PdfToolGalleryHost(
              key: ValueKey<String>(state.uri.toString()),
              galleryState: gallery,
            );
          }
          return PdfToolsHubScreen(
            initialQuery: state.uri.queryParameters['q'] ?? '',
          );
        },
      ),
      GoRoute(
        path: AppRoutes.mergePdf,
        builder: (context, state) => MergePdfScreen(
          initialSourceId: state.uri.queryParameters['source'],
          initialState: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: AppRoutes.splitPdf,
        builder: (context, state) => SplitPdfScreen(
          initialSourceId: state.uri.queryParameters['source'],
          initialState: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: AppRoutes.compressPdf,
        builder: (context, state) {
          final String? lvl = state.uri.queryParameters['level'];
          final CompressionLevel? parsedLevel = lvl == null
              ? null
              : CompressionLevel.values.firstWhere(
                  (CompressionLevel l) => l.name == lvl,
                  orElse: () => CompressionLevel.recommended,
                );
          return CompressPdfScreen(
            initialSourceId: state.uri.queryParameters['source'],
            initialLevel: parsedLevel,
            initialState: state.uri.queryParameters['state'],
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pdfPageSize,
        builder: (context, state) => PageSizeScreen(
          initialSourceId: state.uri.queryParameters['source'],
          initialState: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: AppRoutes.pdfPages,
        builder: (context, state) => RotateDeletePagesScreen(
          initialSourceId: state.uri.queryParameters['source'],
          initialState: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: AppRoutes.imagesToPdf,
        builder: (context, state) => ImagesToPdfScreen(
          initialState: state.uri.queryParameters['state'],
        ),
      ),
      GoRoute(
        path: AppRoutes.textToPdf,
        builder: (context, state) => TextToPdfScreen(
          initialState: state.uri.queryParameters['state'],
        ),
      ),

      // 07 OCR
      GoRoute(
        path: AppRoutes.ocrResult,
        builder: (context, state) {
          final String st = state.uri.queryParameters['state'] ?? 'default';
          return OcrResultScreen(initialState: st);
        },
      ),

      // 08 Trash
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) {
          final String st = state.uri.queryParameters['state'] ?? 'list';
          return TrashScreen(initialState: st);
        },
      ),

      // 09 Settings
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) {
          final scroll = state.uri.queryParameters['scroll'];
          final dialog = state.uri.queryParameters['dialog'];
          final hint = state.uri.queryParameters['hint'] == 'true';
          return SettingsScreen(
            initialScroll: scroll,
            initialDialog: dialog,
            showHintOnStart: hint,
          );
        },
      ),

      // 10 Premium
      GoRoute(
        path: AppRoutes.premium,
        builder: (context, state) {
          final String? plan = state.uri.queryParameters['plan'];
          return PremiumScreen(initialPlan: plan);
        },
      ),

      // 11 First Run (Splash, Onboarding, Permissions, Sign-In)
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          final bool auto = state.uri.queryParameters['auto'] != 'false';
          return SplashScreen(auto: auto);
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) {
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '1') ?? 1;
          return OnboardingScreen(initialPage: page);
        },
      ),
      GoRoute(
        path: AppRoutes.permissions,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          return PermissionsScreen(initialState: st);
        },
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          return SignInScreen(initialState: st);
        },
      ),

      // 12 Global Search
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          final String? q = state.uri.queryParameters['q'];
          final String? ocrParam = state.uri.queryParameters['ocr'];
          final String? folderId = state.uri.queryParameters['folder'];
          return SearchScreen(
            initialState: st,
            initialQuery: q,
            initialOcr: ocrParam == null ? null : ocrParam == 'true',
            initialFolderId: folderId,
          );
        },
      ),
      // 15 Export Host & Success
      GoRoute(
        path: AppRoutes.export,
        builder: (context, state) {
          final String? fmt = state.uri.queryParameters['format'];
          final String? st = state.uri.queryParameters['state'];
          final bool unlockPro = state.uri.queryParameters['pro'] == 'true';
          final ExportFormat? format = ExportFormat.values
              .cast<ExportFormat?>()
              .firstWhere((e) => e?.name == fmt, orElse: () => null);
          final Widget host = ExportHostScreen(
            initialFormat: format,
            initialState: st,
          );
          if (unlockPro) {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
              ],
              child: host,
            );
          }
          return host;
        },
      ),
      GoRoute(
        path: AppRoutes.exportSuccess,
        builder: (context, state) => const ExportSuccessScreen(),
      ),
      // 16 Backup & Sync
      GoRoute(
        path: AppRoutes.backup,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          final Widget screen = BackupSyncScreen(initialState: st);
          if (st == 'signedOut') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                drawerUserProvider.overrideWith(
                  SignedOutDrawerUserNotifier.new,
                ),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),
      // 17 OCR Languages
      GoRoute(
        path: AppRoutes.ocrLanguages,
        builder: (context, state) => OcrLanguageManagerScreen(
          initialState: state.uri.queryParameters['state'],
          initialQuery: state.uri.queryParameters['q'],
        ),
      ),
      // 18 Themes
      GoRoute(
        path: AppRoutes.themes,
        builder: (context, state) {
          final String? modeParam = state.uri.queryParameters['mode'];
          final String? presetParam = state.uri.queryParameters['preset'];
          final String? draftParam = state.uri.queryParameters['draft'];
          final String? amoledParam = state.uri.queryParameters['amoled'];
          final String? proParam = state.uri.queryParameters['pro'];

          AccentPreset? findPreset(String? id) {
            if (id == null) return null;
            for (final AccentPreset p in AccentPresets.all) {
              if (p.id.name == id) return p;
            }
            return null;
          }

          final AccentPreset? draftPreset = findPreset(draftParam);
          final Widget screen = ThemesScreen(
            key: ValueKey<String>(state.uri.toString()),
            initialDraftPresetId: draftPreset?.id,
            initialDraftAmoled: amoledParam == null
                ? null
                : amoledParam == 'true',
          );

          final AccentPreset? activePreset = findPreset(presetParam);
          final ThemeMode? modeOverride = modeParam == 'dark'
              ? ThemeMode.dark
              : (modeParam == 'light'
                    ? ThemeMode.light
                    : (modeParam == 'system' ? ThemeMode.system : null));

          if (modeOverride != null ||
              activePreset != null ||
              amoledParam != null ||
              proParam == 'true') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                if (modeOverride != null)
                  themeModeProvider.overrideWith(
                    () => FixedThemeModeNotifier(modeOverride),
                  ),
                if (activePreset != null)
                  accentPresetProvider.overrideWith(
                    () => FixedAccentPresetNotifier(activePreset),
                  ),
                if (amoledParam != null)
                  amoledProvider.overrideWith(
                    () => FixedAmoledNotifier(amoledParam == 'true'),
                  ),
                if (proParam == 'true')
                  isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
              ],
              child: Consumer(
                builder: (BuildContext context, WidgetRef ref, _) {
                  final ThemeMode mode = ref.watch(themeModeProvider);
                  final AccentPreset preset = ref.watch(accentPresetProvider);
                  final bool isAmoled = ref.watch(amoledProvider);
                  final Brightness platform = MediaQuery.platformBrightnessOf(
                    context,
                  );
                  final bool dark =
                      mode == ThemeMode.dark ||
                      (mode == ThemeMode.system && platform == Brightness.dark);
                  return Theme(
                    data: dark
                        ? AppTheme.darkFor(preset, amoled: isAmoled)
                        : AppTheme.lightFor(preset),
                    child: screen,
                  );
                },
              ),
            );
          }
          return screen;
        },
      ),
      // 19 QR History & Generator
      GoRoute(
        path: AppRoutes.qrHistory,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          final Widget screen = QrHistoryScreen(initialState: st);
          if (st == 'empty') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                qrHistoryRepositoryProvider.overrideWithValue(
                  EmptyQrHistoryRepository(),
                ),
                qrHistoryProvider.overrideWith(QrHistoryNotifier.new),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),
      GoRoute(
        path: AppRoutes.qrGenerator,
        builder: (context, state) {
          final String? typeParam = state.uri.queryParameters['type'];
          final String? prefill = state.uri.queryParameters['prefill'];
          final QrGenerateType? type = QrGenerateType.values
              .cast<QrGenerateType?>()
              .firstWhere((e) => e?.name == typeParam, orElse: () => null);
          return QrGeneratorScreen(initialType: type, initialPrefill: prefill);
        },
      ),
      // 20 Signature Manager & Placement
      GoRoute(
        path: AppRoutes.signatures,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          final Widget screen = SignatureManagerScreen(initialState: st);
          if (st == 'empty') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                signatureRepositoryProvider.overrideWithValue(
                  EmptySignatureRepository(),
                ),
                savedSignaturesProvider.overrideWith(
                  SavedSignaturesNotifier.new,
                ),
              ],
              child: screen,
            );
          }
          if (st == 'padLimit') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                signatureRepositoryProvider.overrideWithValue(
                  _FiveSignatureRepository(),
                ),
                savedSignaturesProvider.overrideWith(
                  SavedSignaturesNotifier.new,
                ),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),
      GoRoute(
        path: AppRoutes.signPlacement,
        builder: (context, state) {
          final String docId =
              state.uri.queryParameters['docId'] ?? 'doc_saved_5';
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 0;
          final int pageCount =
              int.tryParse(state.uri.queryParameters['pageCount'] ?? '') ?? 5;
          final String? st = state.uri.queryParameters['state'];
          return SignPlacementScreen(
            docId: docId,
            pageIndex: page,
            pageCount: pageCount,
            initialState: st,
          );
        },
      ),
      // 21 Annotation Editor
      GoRoute(
        path: AppRoutes.annotate,
        builder: (context, state) {
          final String docId =
              state.uri.queryParameters['docId'] ?? 'doc_saved_5';
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 0;
          final int pageCount =
              int.tryParse(state.uri.queryParameters['pageCount'] ?? '') ?? 5;
          final String? toolParam = state.uri.queryParameters['tool'];
          final String? st = state.uri.queryParameters['state'];
          final AnnotationTool tool = AnnotationTool.values.firstWhere(
            (AnnotationTool t) => t.name == toolParam,
            orElse: () => AnnotationTool.pen,
          );

          final (List<Annotation>? seeded, String? selectedId) = switch (st) {
            'pen' => (MockAnnotations.penPreview, null),
            'highlighter' => (MockAnnotations.highlighterPreview, null),
            'shapes' => (MockAnnotations.shapesPreview, null),
            'whiteout' => (MockAnnotations.whiteoutPreview, null),
            'eraser' => (MockAnnotations.penPreview, null),
            'selectText' => (
              MockAnnotations.selectTextPreview,
              MockAnnotations.sampleText.id,
            ),
            'discardDialog' => (MockAnnotations.penPreview, null),
            _ => (null, null),
          };

          return AnnotationEditorScreen(
            docId: docId,
            pageIndex: page,
            pageCount: pageCount,
            initialTool: tool,
            initialState: st,
            seededAnnotations: seeded,
            seededSelectedId: selectedId,
          );
        },
      ),
      // 22 Watermark & Page Numbers
      GoRoute(
        path: AppRoutes.watermark,
        builder: (context, state) {
          final String docId =
              state.uri.queryParameters['docId'] ?? 'doc_saved_5';
          final int page =
              int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 0;
          final int pageCount =
              int.tryParse(state.uri.queryParameters['pageCount'] ?? '') ?? 5;
          final String? st = state.uri.queryParameters['state'];
          return WatermarkScreen(
            docId: docId,
            initialPage: page,
            pageCount: pageCount,
            initialState: st,
          );
        },
      ),

      // 27 Tags, Favourites, All Documents & Settings Sub-screens (M17)
      GoRoute(
        path: AppRoutes.manageTags,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          if (st == 'empty') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                tagsRepositoryProvider.overrideWithValue(
                  const _EmptyTagsRepository(),
                ),
              ],
              child: ManageTagsScreen(initialState: st),
            );
          }
          return ManageTagsScreen(initialState: st);
        },
      ),
      GoRoute(
        path: AppRoutes.favourites,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          if (st == 'empty') {
            return FavouritesScreen(initialState: st);
          }
          return FavouritesScreen(initialState: st);
        },
      ),
      GoRoute(
        path: AppRoutes.allDocuments,
        builder: (context, state) => const AllDocumentsScreen(),
      ),
      GoRoute(
        path: AppRoutes.pdfSettings,
        builder: (context, state) {
          final String? dialog = state.uri.queryParameters['dialog'];
          return PdfSettingsScreen(initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.savedEmails,
        builder: (context, state) {
          final String? st = state.uri.queryParameters['state'];
          if (st == 'full') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                savedEmailsRepositoryProvider.overrideWithValue(
                  const _FullSavedEmailsRepository(),
                ),
              ],
              child: SavedEmailsScreen(initialState: st),
            );
          }
          return SavedEmailsScreen(initialState: st);
        },
      ),
      GoRoute(
        path: AppRoutes.appLanguage,
        builder: (context, state) {
          final String q = state.uri.queryParameters['q'] ?? '';
          return AppLanguageScreen(initialQuery: q);
        },
      ),
    ],
  );
}

class _FiveSignatureRepository implements SignatureRepository {
  @override
  List<SavedSignature> loadInitial() =>
      <SavedSignature>[
        ...kMockSavedSignatures,
        kMockSavedSignatures[0].copyWith(name: 'Legal Full'),
        kMockSavedSignatures[1].copyWith(name: 'Approval'),
        kMockSavedSignatures[0].copyWith(name: 'Witness'),
      ].asMap().entries.map((e) {
        final SavedSignature s = e.value;
        return SavedSignature(
          id: 'sig_limit_${e.key}',
          name: s.name,
          strokes: s.strokes,
          aspectRatio: s.aspectRatio,
          colorKey: s.colorKey,
          widthNorm: s.widthNorm,
          createdLabel: s.createdLabel,
        );
      }).toList();
}

class _GallerySettingsNotifier extends SettingsNotifier {
  _GallerySettingsNotifier(this._initial);
  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

class _GalleryTagFilterNotifier extends HomeTagFilterNotifier {
  _GalleryTagFilterNotifier(this._initial);
  final String _initial;

  @override
  String? build() => _initial;
}

class _EmptyTagsRepository implements TagsRepository {
  const _EmptyTagsRepository();

  @override
  List<Tag> loadInitialTags() => const <Tag>[];

  @override
  Map<String, Set<String>> loadInitialDocTags() => const <String, Set<String>>{};
}

class _FullSavedEmailsRepository implements SavedEmailsRepository {
  const _FullSavedEmailsRepository();

  @override
  List<SavedEmail> loadInitial() => <SavedEmail>[
    for (int i = 0; i < 10; i++)
      SavedEmail(
        id: 'full_$i',
        address: 'team$i@docscanner.app',
        isDefault: i == 0,
      ),
  ];
}
