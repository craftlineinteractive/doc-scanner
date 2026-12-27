import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide LockState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dev/debug_state_params.dart';
import '../dev/database/database_dev_screen.dart';
import '../dev/fixtures/demo_lock_fixtures.dart';
import '../dev/fixtures/demo_qr_signature_fixtures.dart';
import '../dev/library/library_dev_screen.dart';
import '../dev/scan_lab/scan_lab_screen.dart';
import '../dev/storage/storage_dev_screen.dart';
import '../dev/ui_gallery/components_page.dart';
import '../dev/ui_gallery/ui_gallery_screen.dart';
import '../features/annotation/application/annotation_editor_provider.dart';
import '../features/annotation/application/page_annotations_provider.dart';
import '../features/annotation/domain/annotation.dart';
import '../features/annotation/domain/annotation_repository.dart';
import '../features/annotation/presentation/screens/annotation_editor_screen.dart';
import '../features/camera/presentation/screens/camera_screen.dart';
import '../features/app_lock/application/app_lock_providers.dart';
import '../features/app_lock/application/pin_setup_controller.dart';
import '../features/app_lock/domain/app_lock_settings.dart';
import '../features/app_lock/domain/biometric_policy.dart';
import '../features/app_lock/presentation/screens/app_lock_settings_screen.dart';
import '../features/app_lock/presentation/screens/lock_screen.dart';
import '../features/app_lock/presentation/screens/pin_setup_screen.dart';
import '../features/app_lock/presentation/screens/pin_verify_screen.dart';
import '../features/app_lock/presentation/widgets/privacy_cover.dart';
import '../features/backup/presentation/screens/backup_sync_screen.dart';
import '../features/onboarding/application/permissions_provider.dart';
import '../features/system_states/application/system_state_providers.dart';
import '../features/system_states/domain/connectivity_status.dart';
import '../features/system_states/presentation/screens/not_found_screen.dart';
import '../features/system_states/presentation/screens/system_gallery_preview_screen.dart';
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
import '../features/home/application/library_store.dart';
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
import '../features/signature/domain/saved_signature.dart';
import '../features/signature/domain/signature_repository.dart';
import '../features/signature/presentation/screens/sign_placement_screen.dart';
import '../features/signature/presentation/screens/signature_manager_screen.dart';
import '../features/watermark/presentation/screens/watermark_screen.dart';
import '../features/qr/application/qr_history_provider.dart';
import '../features/qr/domain/qr_generator.dart';
import '../features/qr/domain/qr_history_repository.dart';
import '../features/qr/presentation/screens/qr_generator_screen.dart';
import '../features/qr/presentation/screens/qr_history_screen.dart';
import '../features/themes/application/theme_providers.dart';
import '../features/themes/presentation/screens/themes_screen.dart';
import '../features/trash/presentation/screens/trash_screen.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_presets.dart';
import 'app.dart';
import 'links/link_stack_observer.dart';
import 'm19_routes.dart';
import 'm20_routes.dart';
import 'route_registry.dart';
import 'routes.dart';

/// Optional startup route override used when resetting debug scopes.
final Provider<String?> initialLocationOverrideProvider = Provider<String?>(
  (Ref ref) => null,
);

/// Whether links from other apps go through `ExternalLinkController`. False in
/// debug and profile builds, where the router keeps its developer links.
final Provider<bool> strictLinksProvider = Provider<bool>(
  (Ref ref) => !ref.watch(debugStatesEnabledProvider),
);

/// Provider for application GoRouter instance.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  return createRouter(
    initialLocation: ref.watch(initialLocationOverrideProvider),
    debugStatesEnabled: ref.watch(debugStatesEnabledProvider),
    observers: <NavigatorObserver>[ref.watch(linkStackObserverProvider)],
  );
});

/// Factory function to construct GoRouter configuration.
GoRouter createRouter({
  String? initialLocation,
  bool? debugStatesEnabled,
  List<NavigatorObserver>? observers,
}) {
  final bool allowDebugStates =
      debugStatesEnabled ?? (kDebugMode || kProfileMode);
  late final GoRouter router;
  String? pendingDeepLink;
  router = GoRouter(
    observers: observers,
    // In release `ExternalLinkController` reads the link that started the app.
    overridePlatformDefaultLocation: !allowDebugStates,
    initialLocation:
        initialLocation ?? (kDebugMode ? AppRoutes.gallery : AppRoutes.splash),
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const NotFoundScreen(),
    redirect: (BuildContext context, GoRouterState state) {
      final Uri uri = state.uri;
      // Release links never reach the router; this is the second lock.
      if (uri.hasScheme && !allowDebugStates) return AppRoutes.home;
      if (uri.scheme == 'docscanner') {
        final String rawPath = uri.host.isNotEmpty
            ? '/${uri.host}${uri.path}'
            : (uri.path.isEmpty
                  ? '/'
                  : (uri.path.startsWith('/') ? uri.path : '/${uri.path}'));
        final String query = uri.hasQuery ? '?${uri.query}' : '';
        final String canonicalPath = _normalizeDeepLinkAlias(rawPath);
        if (_isKnownUserSubRoute(canonicalPath)) {
          final String target = '$canonicalPath$query';
          if (pendingDeepLink != target) {
            pendingDeepLink = target;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final String? toPush = pendingDeepLink;
              pendingDeepLink = null;
              if (toPush != null) {
                router.push(toPush);
              }
            });
          }
          return AppRoutes.home;
        }
        return '$canonicalPath$query';
      }
      if (!allowDebugStates && _isDebugOnlyRoute(uri.path)) {
        return AppRoutes.home;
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
      GoRoute(
        path: AppRoutes.databaseDev,
        builder: (context, state) => allowDebugStates
            ? const DatabaseDevScreen()
            : const NotFoundScreen(),
      ),
      GoRoute(
        path: AppRoutes.libraryDev,
        builder: (context, state) => allowDebugStates
            ? const LibraryDevScreen()
            : const NotFoundScreen(),
      ),
      GoRoute(
        path: AppRoutes.storageDev,
        builder: (context, state) => allowDebugStates
            ? const StorageDevScreen()
            : const NotFoundScreen(),
      ),
      GoRoute(
        path: AppRoutes.scanLab,
        // The constant keeps Scan Lab and its test pages out of release code.
        builder: (context, state) => !kReleaseMode && allowDebugStates
            ? const ScanLabScreen()
            : const NotFoundScreen(),
      ),

      // 01 Home
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) {
          final String? mode = readDebugStateParam(
            state.uri,
            'mode',
            allowDebugStates: allowDebugStates,
          );
          final bool showOverflow = readDebugBoolParam(
            state.uri,
            'overflow',
            allowDebugStates: allowDebugStates,
          );
          final bool importExpanded = readDebugBoolParam(
            state.uri,
            'importExpanded',
            allowDebugStates: allowDebugStates,
          );
          final bool showAddSheet = readDebugBoolParam(
            state.uri,
            'addSheet',
            allowDebugStates: allowDebugStates,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final String? tagsRaw = readDebugStateParam(
            state.uri,
            'tags',
            allowDebugStates: allowDebugStates,
          );
          final bool? tagsParam = tagsRaw == 'true'
              ? true
              : (tagsRaw == 'false' ? false : null);
          final String? favsRaw = readDebugStateParam(
            state.uri,
            'favs',
            allowDebugStates: allowDebugStates,
          );
          final bool? favsParam = favsRaw == 'true'
              ? true
              : (favsRaw == 'false' ? false : null);
          final String? toolsRaw = readDebugStateParam(
            state.uri,
            'tools',
            allowDebugStates: allowDebugStates,
          );
          final bool? toolsParam = toolsRaw == 'false'
              ? false
              : (toolsRaw == 'true' ? true : null);
          final String? recentRaw = readDebugStateParam(
            state.uri,
            'recent',
            allowDebugStates: allowDebugStates,
          );
          final bool? recentParam = recentRaw == 'false'
              ? false
              : (recentRaw == 'true' ? true : null);
          final int? limitParam = allowDebugStates
              ? int.tryParse(state.uri.queryParameters['limit'] ?? '')
              : null;
          final String? filterTag = readDebugStateParam(
            state.uri,
            'filterTag',
            allowDebugStates: allowDebugStates,
          );
          final bool offline = readDebugBoolParam(
            state.uri,
            'offline',
            allowDebugStates: allowDebugStates,
          );
          final bool loading = readDebugBoolParam(
            state.uri,
            'loading',
            allowDebugStates: allowDebugStates,
          );
          final bool lockPreview = readDebugBoolParam(
            state.uri,
            'lockPreview',
            allowDebugStates: allowDebugStates,
          );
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
              if (offline)
                connectionStatusProvider.overrideWith(
                  _OfflineConnectionNotifier.new,
                ),
              if (loading)
                homeLoadingProvider.overrideWith(_HomeLoadingTrueNotifier.new),
              if (lockPreview)
                pinVaultProvider.overrideWithValue(
                  InMemoryPinVault(initialPin: kDemoPreviewPin),
                ),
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
            libraryRepositoryProvider.overrideWith(buildEmptyLibraryRepository),
            libraryStoreProvider.overrideWith(LibraryStoreNotifier.new),
          ],
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.folderDetail,
        builder: (context, state) {
          final String id =
              sanitizeIdParam(state.pathParameters['id']) ?? 'folder_client_files';
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final String? view = readDebugStateParam(
            state.uri,
            'view',
            allowDebugStates: allowDebugStates,
          );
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
          final folder = sanitizeIdParam(state.uri.queryParameters['folder']);
          final addTo = sanitizeIdParam(state.uri.queryParameters['add']);
          final mode = sanitizeIdParam(state.uri.queryParameters['mode']);
          final panel = readDebugStateParam(
            state.uri,
            'panel',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          final flash = readDebugStateParam(
            state.uri,
            'flash',
            allowDebugStates: allowDebugStates,
          );
          final qr = readDebugStateParam(
            state.uri,
            'qr',
            allowDebugStates: allowDebugStates,
          );
          final perm = readDebugStateParam(
            state.uri,
            'perm',
            allowDebugStates: allowDebugStates,
          );
          final screen = CameraScreen(
            initialMode: mode,
            initialPanel: panel,
            initialDialog: dialog,
            initialFlash: flash,
            initialQrType: qr,
            folderId: folder,
            addTo: addTo,
          );
          if (perm == 'denied' || perm == 'permanent') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                permissionsProvider.overrideWith(
                  () => _GalleryPermissionsNotifier(
                    perm == 'permanent'
                        ? PermissionStatus.permanentlyDenied
                        : PermissionStatus.denied,
                  ),
                ),
              ],
              child: screen,
            );
          }
          return screen;
        },
      ),

      // 04 Scan Review
      GoRoute(
        path: AppRoutes.adjust,
        builder: (context, state) {
          final sheet = readDebugStateParam(
            state.uri,
            'sheet',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          final drag = readDebugStateParam(
            state.uri,
            'drag',
            allowDebugStates: allowDebugStates,
          );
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
          final sheet = readDebugStateParam(
            state.uri,
            'sheet',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          final drag = readDebugStateParam(
            state.uri,
            'drag',
            allowDebugStates: allowDebugStates,
          );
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
          final mode = readDebugStateParam(
            state.uri,
            'mode',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          return ReviewScanScreen(initialMode: mode, initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.reviewScanShort,
        builder: (context, state) {
          final mode = readDebugStateParam(
            state.uri,
            'mode',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          return ReviewScanScreen(initialMode: mode, initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.arrangePages,
        builder: (context, state) => ArrangePagesScreen(
          documentId: sanitizeIdParam(state.uri.queryParameters['id']),
        ),
      ),
      GoRoute(
        path: AppRoutes.arrangePagesShort,
        builder: (context, state) => ArrangePagesScreen(
          documentId: sanitizeIdParam(state.uri.queryParameters['id']),
        ),
      ),

      // 05 Document Viewer
      GoRoute(
        path: AppRoutes.postScanViewer,
        builder: (context, state) {
          final String docId =
              sanitizeIdParam(state.uri.queryParameters['id']) ?? 'doc_post_scan';
          final String? tier = readDebugStateParam(
            state.uri,
            'tier',
            allowDebugStates: allowDebugStates,
          );
          final String? panel = readDebugStateParam(
            state.uri,
            'panel',
            allowDebugStates: allowDebugStates,
          );
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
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
          final String docId =
              sanitizeIdParam(state.uri.queryParameters['id']) ?? 'doc_saved_5';
          final int? frame = allowDebugStates
              ? int.tryParse(state.uri.queryParameters['frame'] ?? '')
              : null;
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
          final bool showOverlay = readDebugBoolParam(
            state.uri,
            'overlay',
            allowDebugStates: allowDebugStates,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final Widget screen = SavedDocumentViewerScreen(
            initialDocId: docId,
            initialFrame: frame,
            initialPageIndex: page,
            initialState: st,
          );
          if (showOverlay) {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                annotationRepositoryProvider.overrideWithValue(
                  InMemoryAnnotationRepository(
                    initial: <String, Map<int, List<Annotation>>>{
                      docId: <int, List<Annotation>>{
                        page: DemoAnnotations.viewerOverlayPreview,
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
          final String docId =
              sanitizeIdParam(state.uri.queryParameters['id']) ?? 'doc_multi_4';
          final String st =
              readDebugStateParam(
                state.uri,
                'state',
                allowDebugStates: allowDebugStates,
              ) ??
              'grid';
          final String q =
              readDebugStateParam(
                state.uri,
                'q',
                allowDebugStates: allowDebugStates,
              ) ??
              'Invoice';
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
          final String st =
              readDebugStateParam(
                state.uri,
                'state',
                allowDebugStates: allowDebugStates,
              ) ??
              'default';
          final String q =
              readDebugStateParam(
                state.uri,
                'q',
                allowDebugStates: allowDebugStates,
              ) ??
              'Financial';
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
          final String? title = sanitizeQueryText(
            state.uri.queryParameters['title'],
          );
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
          final String? gallery = readDebugStateParam(
            state.uri,
            'gallery',
            allowDebugStates: allowDebugStates,
          );
          if (gallery != null && gallery.isNotEmpty) {
            return PdfToolGalleryHost(
              key: ValueKey<String>(state.uri.toString()),
              galleryState: gallery,
            );
          }
          return PdfToolsHubScreen(
            initialQuery:
                sanitizeQueryText(state.uri.queryParameters['q']) ?? '',
          );
        },
      ),
      GoRoute(
        path: AppRoutes.mergePdf,
        builder: (context, state) => MergePdfScreen(
          initialSourceId: sanitizeIdParam(state.uri.queryParameters['source']),
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.splitPdf,
        builder: (context, state) => SplitPdfScreen(
          initialSourceId: sanitizeIdParam(state.uri.queryParameters['source']),
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.compressPdf,
        builder: (context, state) {
          final String? lvl = readDebugStateParam(
            state.uri,
            'level',
            allowDebugStates: allowDebugStates,
          );
          final CompressionLevel? parsedLevel = lvl == null
              ? null
              : CompressionLevel.values.firstWhere(
                  (CompressionLevel l) => l.name == lvl,
                  orElse: () => CompressionLevel.recommended,
                );
          return CompressPdfScreen(
            initialSourceId: sanitizeIdParam(state.uri.queryParameters['source']),
            initialLevel: parsedLevel,
            initialState: readDebugStateParam(
              state.uri,
              'state',
              allowDebugStates: allowDebugStates,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pdfPageSize,
        builder: (context, state) => PageSizeScreen(
          initialSourceId: sanitizeIdParam(state.uri.queryParameters['source']),
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.pdfPages,
        builder: (context, state) => RotateDeletePagesScreen(
          initialSourceId: sanitizeIdParam(state.uri.queryParameters['source']),
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.imagesToPdf,
        builder: (context, state) => ImagesToPdfScreen(
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.textToPdf,
        builder: (context, state) => TextToPdfScreen(
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
        ),
      ),

      // 07 OCR
      GoRoute(
        path: AppRoutes.ocrResult,
        builder: (context, state) {
          final String st =
              readDebugStateParam(
                state.uri,
                'state',
                allowDebugStates: allowDebugStates,
              ) ??
              'default';
          return OcrResultScreen(initialState: st);
        },
      ),

      // 08 Trash
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) {
          final String st =
              readDebugStateParam(
                state.uri,
                'state',
                allowDebugStates: allowDebugStates,
              ) ??
              'list';
          return TrashScreen(initialState: st);
        },
      ),

      // 09 Settings
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) {
          final scroll = readDebugStateParam(
            state.uri,
            'scroll',
            allowDebugStates: allowDebugStates,
          );
          final dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          final hint = readDebugBoolParam(
            state.uri,
            'hint',
            allowDebugStates: allowDebugStates,
          );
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
          final String? plan = sanitizeIdParam(state.uri.queryParameters['plan']);
          return PremiumScreen(initialPlan: plan);
        },
      ),

      GoRoute(
        path: AppRoutes.proStart,
        builder: (_, _) => const PremiumScreen(isStart: true),
      ),

      // 11 First Run (Splash, Onboarding, Permissions, Sign-In)
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) {
          final bool auto = allowDebugStates
              ? state.uri.queryParameters['auto'] != 'false'
              : true;
          return SplashScreen(auto: auto);
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) {
          final int page = allowDebugStates
              ? sanitizeIntParam(
                  state.uri.queryParameters['page'],
                  min: 1,
                  max: 3,
                  fallback: 1,
                )
              : 1;
          return OnboardingScreen(initialPage: page);
        },
      ),
      GoRoute(
        path: AppRoutes.permissions,
        builder: (context, state) {
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          return PermissionsScreen(initialState: st);
        },
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) {
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          return SignInScreen(initialState: st);
        },
      ),

      // 12 Global Search
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) {
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final String? q = sanitizeQueryText(state.uri.queryParameters['q']);
          final String? ocrParam = state.uri.queryParameters['ocr'];
          final String? folderId = sanitizeIdParam(
            state.uri.queryParameters['folder'],
          );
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
          final String? fmt = readDebugStateParam(
            state.uri,
            'format',
            allowDebugStates: allowDebugStates,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final bool unlockPro = readDebugBoolParam(
            state.uri,
            'pro',
            allowDebugStates: allowDebugStates,
          );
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
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          initialState: readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          ),
          initialQuery: sanitizeQueryText(state.uri.queryParameters['q']),
        ),
      ),
      // 18 Themes
      GoRoute(
        path: AppRoutes.themes,
        builder: (context, state) {
          final String? modeParam = readDebugStateParam(
            state.uri,
            'mode',
            allowDebugStates: allowDebugStates,
          );
          final String? presetParam = readDebugStateParam(
            state.uri,
            'preset',
            allowDebugStates: allowDebugStates,
          );
          final String? draftParam = readDebugStateParam(
            state.uri,
            'draft',
            allowDebugStates: allowDebugStates,
          );
          final String? amoledParam = readDebugStateParam(
            state.uri,
            'amoled',
            allowDebugStates: allowDebugStates,
          );
          final String? proParam = readDebugStateParam(
            state.uri,
            'pro',
            allowDebugStates: allowDebugStates,
          );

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
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          final String? typeParam = readDebugStateParam(
            state.uri,
            'type',
            allowDebugStates: allowDebugStates,
          );
          final String? prefill = readDebugStateParam(
            state.uri,
            'prefill',
            allowDebugStates: allowDebugStates,
          );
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
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
              sanitizeIdParam(state.uri.queryParameters['docId']) ?? 'doc_saved_5';
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
          final int pageCount = sanitizeIntParam(
            state.uri.queryParameters['pageCount'],
            min: 1,
            fallback: 5,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
              sanitizeIdParam(state.uri.queryParameters['docId']) ?? 'doc_saved_5';
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
          final int pageCount = sanitizeIntParam(
            state.uri.queryParameters['pageCount'],
            min: 1,
            fallback: 5,
          );
          final String? toolParam = sanitizeIdParam(
            state.uri.queryParameters['tool'],
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final AnnotationTool tool = AnnotationTool.values.firstWhere(
            (AnnotationTool t) => t.name == toolParam,
            orElse: () => AnnotationTool.pen,
          );

          final (List<Annotation>? seeded, String? selectedId) = switch (st) {
            'pen' => (DemoAnnotations.penPreview, null),
            'highlighter' => (DemoAnnotations.highlighterPreview, null),
            'shapes' => (DemoAnnotations.shapesPreview, null),
            'whiteout' => (DemoAnnotations.whiteoutPreview, null),
            'eraser' => (DemoAnnotations.penPreview, null),
            'selectText' => (
              DemoAnnotations.selectTextPreview,
              DemoAnnotations.sampleText.id,
            ),
            'discardDialog' => (DemoAnnotations.penPreview, null),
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
              sanitizeIdParam(state.uri.queryParameters['docId']) ?? 'doc_saved_5';
          final int page = sanitizeIntParam(state.uri.queryParameters['page']);
          final int pageCount = sanitizeIntParam(
            state.uri.queryParameters['pageCount'],
            min: 1,
            fallback: 5,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          final String? dialog = readDebugStateParam(
            state.uri,
            'dialog',
            allowDebugStates: allowDebugStates,
          );
          return PdfSettingsScreen(initialDialog: dialog);
        },
      ),
      GoRoute(
        path: AppRoutes.savedEmails,
        builder: (context, state) {
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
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
          final String q =
              sanitizeQueryText(state.uri.queryParameters['q']) ?? '';
          return AppLanguageScreen(initialQuery: q);
        },
      ),

      // 28 App Lock & System States (M18)
      GoRoute(
        path: AppRoutes.appLockSettings,
        builder: (context, state) {
          final String? gallery = readDebugStateParam(
            state.uri,
            'gallery',
            allowDebugStates: allowDebugStates,
          );
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          final bool enabled =
              gallery == 'enabled' ||
              gallery == 'bioUnavailable' ||
              st == 'turnOffDialog' ||
              st == 'timeoutDialog';
          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              if (enabled) ...[
                pinVaultProvider.overrideWithValue(
                  InMemoryPinVault(initialPin: kDemoPreviewPin),
                ),
                appLockSettingsProvider.overrideWith(
                  () => _GalleryAppLockSettingsNotifier(
                    AppLockSettings(
                      enabled: true,
                      biometricEnabled: gallery == 'enabled',
                    ),
                  ),
                ),
              ],
              if (gallery == 'bioUnavailable')
                biometricProvider.overrideWithValue(
                  const MockBiometricAuthenticator(
                    mockAvailability: BiometricAvailability.notEnrolled,
                  ),
                ),
            ],
            child: AppLockSettingsScreen(initialState: st),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pinSetup,
        builder: (context, state) {
          final bool isChange = state.uri.queryParameters['change'] == 'true';
          final String? gallery = readDebugStateParam(
            state.uri,
            'gallery',
            allowDebugStates: allowDebugStates,
          );
          if (gallery != null) {
            final PinSetupState seeded = switch (gallery) {
              'create3' => const PinSetupState(
                step: PinSetupStep.create,
                enteredDigits: '246',
              ),
              'confirm' => const PinSetupState(
                step: PinSetupStep.confirm,
                firstEntry: kDemoPreviewPin,
              ),
              'mismatch' => const PinSetupState(
                step: PinSetupStep.confirm,
                firstEntry: kDemoPreviewPin,
                mismatchCount: 1,
                error: "PINs don't match",
              ),
              'tooEasy' => const PinSetupState(
                step: PinSetupStep.create,
                error: 'That PIN is too easy to guess',
              ),
              _ => const PinSetupState(),
            };
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                pinSetupProvider.overrideWith(
                  () => _GalleryPinSetupController(seeded),
                ),
              ],
              child: PinSetupScreen(isChangePin: isChange),
            );
          }
          return PinSetupScreen(isChangePin: isChange);
        },
      ),
      GoRoute(
        path: AppRoutes.lock,
        builder: (context, state) {
          final String? gallery = readDebugStateParam(
            state.uri,
            'gallery',
            allowDebugStates: allowDebugStates,
          );
          if (gallery == 'privacyCover') {
            return const PrivacyCover();
          }
          final DateTime fixedNow = DateTime(2026, 11, 4, 12, 0, 0);
          final bool docGate = gallery == 'docGate';
          final bool bio = gallery == 'biometric';
          final bool lockout = gallery == 'lockout';
          final bool wrong = gallery == 'wrongAttempt';
          final int seededDigits = gallery == 'twoDigits' ? 2 : 0;

          return ProviderScope(
            key: ValueKey<String>(state.uri.toString()),
            overrides: [
              clockProvider.overrideWithValue(() => fixedNow),
              pinVaultProvider.overrideWithValue(
                InMemoryPinVault(initialPin: kDemoPreviewPin),
              ),
              appLockSettingsProvider.overrideWith(
                () => _GalleryAppLockSettingsNotifier(
                  AppLockSettings(enabled: true, biometricEnabled: bio),
                ),
              ),
              lockStateProvider.overrideWith(
                () => _GalleryLockStateNotifier(
                  LockState(
                    locked: true,
                    failedAttempts: lockout ? 5 : (wrong ? 3 : 0),
                    lockedUntil: lockout
                        ? fixedNow.add(const Duration(seconds: 30))
                        : null,
                  ),
                ),
              ),
            ],
            child: LockScreen(
              mode: docGate
                  ? LockScreenMode.documentGate
                  : LockScreenMode.appLock,
              documentTitle: docGate ? kDemoLockedDocTitle : null,
              seededEnteredCount: seededDigits,
              seededErrorMessage: wrong
                  ? 'Incorrect PIN · 2 attempts left before a temporary lock'
                  : null,
              freezeCountdown: lockout,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.pinVerify,
        builder: (context, state) {
          final String? purpose = sanitizeIdParam(
            state.uri.queryParameters['purpose'],
          );
          return PinVerifyScreen(purpose: purpose);
        },
      ),
      ...buildM19Routes(debugStatesEnabled: allowDebugStates),
      ...buildM20Routes(debugStatesEnabled: allowDebugStates),
      GoRoute(
        path: '/dev/system-preview',
        builder: (context, state) {
          final String preview =
              state.uri.queryParameters['type'] ?? 'noInternet';
          if (preview == 'offlineBackup') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                connectionStatusProvider.overrideWith(
                  _OfflineConnectionNotifier.new,
                ),
              ],
              child: const BackupSyncScreen(initialState: 'ready'),
            );
          }
          if (preview == 'offlineOcr') {
            return ProviderScope(
              key: ValueKey<String>(state.uri.toString()),
              overrides: [
                connectionStatusProvider.overrideWith(
                  _OfflineConnectionNotifier.new,
                ),
              ],
              child: const OcrLanguageManagerScreen(),
            );
          }
          final String? st = readDebugStateParam(
            state.uri,
            'state',
            allowDebugStates: allowDebugStates,
          );
          return SystemGalleryPreviewScreen(preview: preview, state: st);
        },
      ),
    ],
  );
  return router;
}

class _FiveSignatureRepository implements SignatureRepository {
  @override
  List<SavedSignature> loadInitial() =>
      <SavedSignature>[
        ...kDemoSavedSignatures,
        kDemoSavedSignatures[0].copyWith(name: 'Legal Full'),
        kDemoSavedSignatures[1].copyWith(name: 'Approval'),
        kDemoSavedSignatures[0].copyWith(name: 'Witness'),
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

class _OfflineConnectionNotifier extends ConnectionStatusNotifier {
  @override
  ConnectionStatus build() => ConnectionStatus.offline;
}

class _HomeLoadingTrueNotifier extends HomeLoadingNotifier {
  @override
  bool build() => true;
}

class _GalleryPermissionsNotifier extends PermissionsNotifier {
  _GalleryPermissionsNotifier(this._camStatus);
  final PermissionStatus _camStatus;

  @override
  PermissionsState build() => PermissionsState(camera: _camStatus);

  /// A preview must not ask the phone, even outside demo mode.
  @override
  bool get isLive => false;
}

class _GalleryAppLockSettingsNotifier extends AppLockSettingsNotifier {
  _GalleryAppLockSettingsNotifier(this._initial);
  final AppLockSettings _initial;

  @override
  AppLockSettings build() => _initial;
}

class _GalleryLockStateNotifier extends LockStateNotifier {
  _GalleryLockStateNotifier(this._initial);
  final LockState _initial;

  @override
  LockState build() => _initial;
}

class _GalleryPinSetupController extends PinSetupController {
  _GalleryPinSetupController(this._initial);
  final PinSetupState _initial;

  @override
  PinSetupState build() => _initial;
}

String _normalizeDeepLinkAlias(String rawPath) {
  return switch (rawPath) {
    AppRoutes.adjustShort => AppRoutes.adjust,
    AppRoutes.reviewScanShort => AppRoutes.reviewScan,
    AppRoutes.arrangePagesShort => AppRoutes.arrangePages,
    AppRoutes.pageManagerShort => AppRoutes.pageManager,
    _ => rawPath,
  };
}

bool _isKnownUserSubRoute(String path) {
  if (path == '/' ||
      path == AppRoutes.home ||
      path == AppRoutes.homeEmpty ||
      path == AppRoutes.splash ||
      path == AppRoutes.onboarding ||
      path == AppRoutes.permissions ||
      path == AppRoutes.signIn ||
      path == AppRoutes.proStart ||
      path == AppRoutes.lock ||
      path.startsWith('/dev/')) {
    return false;
  }
  if (path.startsWith('/folders/') && path.length > '/folders/'.length) {
    return true;
  }
  return kAllAppRoutes.any(
    (AppRouteSpec s) => s.kind != AppRouteKind.devPreview && s.path == path,
  );
}

bool _isDebugOnlyRoute(String path) {
  return path == AppRoutes.lock ||
      path == AppRoutes.homeEmpty ||
      path == AppRoutes.drawerSignedIn ||
      path == AppRoutes.drawerSignedOut ||
      path == AppRoutes.drawerToolsOther ||
      path.startsWith('/dev');
}
