import '../route_registry.dart';
import '../routes.dart';

/// What a `docscanner://` link from another app may do with one route.
enum ExternalLinkAction {
  /// Opens the screen itself, without any parameters.
  open,

  /// Opens a document named by the `id` parameter.
  document,

  /// Opens a folder named in the path.
  folder,

  /// Opens the safe screen in [ExternalLinkPolicy.route] instead.
  instead,

  /// Goes to Home.
  home,
}

/// The external-link decision for one registered route.
class ExternalLinkPolicy {
  const ExternalLinkPolicy(this.action, {this.route});

  const ExternalLinkPolicy.instead(String this.route)
    : action = ExternalLinkAction.instead;

  final ExternalLinkAction action;

  /// The screen opened in place of the linked one.
  final String? route;
}

const ExternalLinkPolicy _open = ExternalLinkPolicy(ExternalLinkAction.open);
const ExternalLinkPolicy _home = ExternalLinkPolicy(ExternalLinkAction.home);
const ExternalLinkPolicy _settings = ExternalLinkPolicy.instead(
  AppRoutes.settings,
);
const ExternalLinkPolicy _pdfTools = ExternalLinkPolicy.instead(
  AppRoutes.pdfToolsHub,
);

/// The allowlist. A route that is missing here is never opened by a link, and
/// a test fails until every route in [kAllAppRoutes] has a decision.
const Map<String, ExternalLinkPolicy> kExternalLinkPolicies =
    <String, ExternalLinkPolicy>{
      // Opened as they are: they only show something or wait for a tap.
      AppRoutes.search: _open,
      AppRoutes.favourites: _open,
      AppRoutes.allDocuments: _open,
      AppRoutes.manageTags: _open,
      AppRoutes.trash: _open,
      AppRoutes.settings: _open,
      AppRoutes.themes: _open,
      AppRoutes.pdfSettings: _open,
      AppRoutes.appLanguage: _open,
      AppRoutes.ocrLanguages: _open,
      AppRoutes.pdfToolsHub: _open,
      AppRoutes.qrHistory: _open,
      AppRoutes.qrGenerator: _open,
      AppRoutes.signatures: _open,
      AppRoutes.premium: _open,
      AppRoutes.storage: _open,
      AppRoutes.backup: _open,
      AppRoutes.account: _open,
      AppRoutes.help: _open,
      AppRoutes.feedback: _open,
      AppRoutes.about: _open,
      AppRoutes.privacy: _open,
      AppRoutes.terms: _open,

      // One document or folder, checked before it opens.
      AppRoutes.pageManager: ExternalLinkPolicy(ExternalLinkAction.document),
      AppRoutes.pageManagerShort: ExternalLinkPolicy(
        ExternalLinkAction.document,
        route: AppRoutes.pageManager,
      ),
      AppRoutes.savedViewer: ExternalLinkPolicy(ExternalLinkAction.document),
      AppRoutes.folderDetail: ExternalLinkPolicy(ExternalLinkAction.folder),

      // Sensitive screens: the safe screen before them.
      AppRoutes.deleteAccount: ExternalLinkPolicy.instead(AppRoutes.account),
      AppRoutes.appLockSettings: _settings,
      AppRoutes.pinSetup: _settings,
      AppRoutes.pinVerify: _settings,
      AppRoutes.savedEmails: _settings,
      AppRoutes.localBackup: _settings,
      AppRoutes.importExport: _settings,
      AppRoutes.pdfViewer: _pdfTools,
      AppRoutes.mergePdf: _pdfTools,
      AppRoutes.splitPdf: _pdfTools,
      AppRoutes.compressPdf: _pdfTools,
      AppRoutes.pdfPageSize: _pdfTools,
      AppRoutes.pdfPages: _pdfTools,
      AppRoutes.imagesToPdf: _pdfTools,
      AppRoutes.textToPdf: _pdfTools,

      // Steps inside a flow, or screens that need something chosen first.
      AppRoutes.home: _home,
      AppRoutes.splash: _home,
      AppRoutes.onboarding: _home,
      AppRoutes.permissions: _home,
      AppRoutes.signIn: _home,
      AppRoutes.camera: _home,
      AppRoutes.adjust: _home,
      AppRoutes.adjustShort: _home,
      AppRoutes.reviewScan: _home,
      AppRoutes.reviewScanShort: _home,
      AppRoutes.arrangePages: _home,
      AppRoutes.arrangePagesShort: _home,
      AppRoutes.postScanViewer: _home,
      AppRoutes.ocrResult: _home,
      AppRoutes.signPlacement: _home,
      AppRoutes.annotate: _home,
      AppRoutes.watermark: _home,
      AppRoutes.export: _home,
      AppRoutes.exportSuccess: _home,
      AppRoutes.lock: _home,

      // Developer and preview routes.
      AppRoutes.homeEmpty: _home,
      AppRoutes.gallery: _home,
      AppRoutes.components: _home,
      AppRoutes.databaseDev: _home,
      AppRoutes.libraryDev: _home,
      AppRoutes.storageDev: _home,
      AppRoutes.scanLab: _home,
      AppRoutes.drawerSignedIn: _home,
      AppRoutes.drawerSignedOut: _home,
      AppRoutes.drawerToolsOther: _home,
    };

/// First-run screens. A link waits until none of them is on screen.
const Set<String> kLinkFirstRunRoutes = <String>{
  AppRoutes.splash,
  AppRoutes.onboarding,
  AppRoutes.permissions,
  AppRoutes.signIn,
};

/// Screens that can hold unsaved work. A link waits until they are closed.
const Set<String> kLinkWorkRoutes = <String>{
  ...kLinkLeaveConfirmRoutes,
  AppRoutes.camera,
  AppRoutes.adjust,
  AppRoutes.adjustShort,
  AppRoutes.reviewScan,
  AppRoutes.reviewScanShort,
  AppRoutes.arrangePages,
  AppRoutes.arrangePagesShort,
  AppRoutes.postScanViewer,
  AppRoutes.ocrResult,
  AppRoutes.signPlacement,
  AppRoutes.watermark,
  AppRoutes.export,
  AppRoutes.mergePdf,
  AppRoutes.splitPdf,
  AppRoutes.compressPdf,
  AppRoutes.pdfPageSize,
  AppRoutes.imagesToPdf,
  AppRoutes.textToPdf,
  AppRoutes.qrGenerator,
  AppRoutes.themes,
  AppRoutes.pinSetup,
  AppRoutes.pinVerify,
  AppRoutes.deleteAccount,
};

/// Work screens that already ask before leaving with unsaved changes.
const Set<String> kLinkLeaveConfirmRoutes = <String>{
  AppRoutes.annotate,
  AppRoutes.pdfPages,
  AppRoutes.feedback,
};
