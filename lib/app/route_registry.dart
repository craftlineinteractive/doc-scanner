import 'routes.dart';

/// Category of an [AppRoutes] constant for navigation auditing.
enum AppRouteKind {
  /// Primary or sub-screen reachable from Home/First-run/parent screens.
  screen,

  /// Redirect alias mapping a short deep-link path to a canonical route.
  alias,

  /// Flow-internal or preview-only route not opened by a direct tile tap.
  flowOnly,

  /// Developer gallery or preview route excluded from production user flows.
  devPreview,
}

/// Static audit entry describing one registered route constant.
class AppRouteSpec {
  const AppRouteSpec(
    this.name,
    this.path,
    this.kind,
    this.reachableVia,
  );

  final String name;
  final String path;
  final AppRouteKind kind;
  final String reachableVia;
}

/// Single authoritative inventory of every constant in [AppRoutes].
const List<AppRouteSpec> kAllAppRoutes = <AppRouteSpec>[
  // First-run & Search
  AppRouteSpec('splash', AppRoutes.splash, AppRouteKind.screen, 'App cold start initialLocation -> Onboarding / Home'),
  AppRouteSpec('onboarding', AppRoutes.onboarding, AppRouteKind.screen, 'Splash auto-advance (onboardingDone == false)'),
  AppRouteSpec('permissions', AppRoutes.permissions, AppRouteKind.screen, 'Onboarding Skip / Get Started'),
  AppRouteSpec('signIn', AppRoutes.signIn, AppRouteKind.screen, 'Permissions Skip/Allow, Account, Drive Link sheet'),
  AppRouteSpec('search', AppRoutes.search, AppRouteKind.screen, 'Home search bar, Folder search, AllDocs/Favourites'),

  // Home, Folders & Library
  AppRouteSpec('home', AppRoutes.home, AppRouteKind.screen, 'SignIn/First-run finish, Back to home CTAs'),
  AppRouteSpec('homeEmpty', AppRoutes.homeEmpty, AppRouteKind.devPreview, 'Gallery/preview empty-library route'),
  AppRouteSpec('folderDetail', AppRoutes.folderDetail, AppRouteKind.screen, 'Home folder card, Search folder hit'),
  AppRouteSpec('favourites', AppRoutes.favourites, AppRouteKind.screen, 'Drawer Favourites, Home Favourites See all'),
  AppRouteSpec('allDocuments', AppRoutes.allDocuments, AppRouteKind.screen, 'Home View all documents footer'),
  AppRouteSpec('manageTags', AppRoutes.manageTags, AppRouteKind.screen, 'Drawer Tags, Home tags Manage, TagPicker'),

  // Camera & Scan Review
  AppRouteSpec('camera', AppRoutes.camera, AppRouteKind.screen, 'Home/Folder/Empty CTA, Viewer Retake, QR/Sign'),
  AppRouteSpec('adjust', AppRoutes.adjust, AppRouteKind.screen, 'Camera shutter capture'),
  AppRouteSpec('adjustShort', AppRoutes.adjustShort, AppRouteKind.alias, 'Short deep-link alias for /scan/adjust'),
  AppRouteSpec('reviewScan', AppRoutes.reviewScan, AppRouteKind.screen, 'Adjust Done/Next'),
  AppRouteSpec('reviewScanShort', AppRoutes.reviewScanShort, AppRouteKind.alias, 'Short deep-link alias for /scan/review'),
  AppRouteSpec('arrangePages', AppRoutes.arrangePages, AppRouteKind.screen, 'ReviewScan Reorder, Viewer Edit All/More'),
  AppRouteSpec('arrangePagesShort', AppRoutes.arrangePagesShort, AppRouteKind.alias, 'Short deep-link alias for /scan/arrange'),

  // Viewers, Annotations, Signatures, Watermark, OCR
  AppRouteSpec('postScanViewer', AppRoutes.postScanViewer, AppRouteKind.screen, 'ReviewScan Done / Save'),
  AppRouteSpec('savedViewer', AppRoutes.savedViewer, AppRouteKind.screen, 'PageManager page tap, Search page hit'),
  AppRouteSpec('pageManager', AppRoutes.pageManager, AppRouteKind.screen, 'Home/Folder/Search/Favourites document card'),
  AppRouteSpec('pageManagerShort', AppRoutes.pageManagerShort, AppRouteKind.alias, 'Short deep-link alias for /viewer/pages'),
  AppRouteSpec('pdfViewer', AppRoutes.pdfViewer, AppRouteKind.screen, 'Drawer/Menu/SavedViewer Open PDF, Dispatcher'),
  AppRouteSpec('ocrResult', AppRoutes.ocrResult, AppRouteKind.screen, 'PageManager OCR action, PDF Viewer OCR, Toolkit'),
  AppRouteSpec('ocrLanguages', AppRoutes.ocrLanguages, AppRouteKind.screen, 'Settings OCR, Storage, Camera LanguagePicker'),
  AppRouteSpec('signatures', AppRoutes.signatures, AppRouteKind.screen, 'Drawer Signature, Home Tools row, SignPlacement'),
  AppRouteSpec('signPlacement', AppRoutes.signPlacement, AppRouteKind.screen, 'Saved/PostScan Viewer Sign, PDF Toolkit'),
  AppRouteSpec('annotate', AppRoutes.annotate, AppRouteKind.screen, 'Saved/PostScan Viewer Annotate/Erase, PDF Viewer'),
  AppRouteSpec('watermark', AppRoutes.watermark, AppRouteKind.screen, 'Saved/PostScan Viewer Watermark, PDF Viewer'),

  // PDF Tools
  AppRouteSpec('pdfToolsHub', AppRoutes.pdfToolsHub, AppRouteKind.screen, 'Home overflow menu, Drawer PDF Tools / Edit'),
  AppRouteSpec('mergePdf', AppRoutes.mergePdf, AppRouteKind.screen, 'Home Tools row, PDF Tools Hub, Toolkit'),
  AppRouteSpec('splitPdf', AppRoutes.splitPdf, AppRouteKind.screen, 'PDF Tools Hub, PDF Viewer Toolkit'),
  AppRouteSpec('compressPdf', AppRoutes.compressPdf, AppRouteKind.screen, 'Home Tools row, PDF Tools Hub, Viewer'),
  AppRouteSpec('pdfPageSize', AppRoutes.pdfPageSize, AppRouteKind.screen, 'PDF Tools Hub, PDF Viewer Toolkit'),
  AppRouteSpec('pdfPages', AppRoutes.pdfPages, AppRouteKind.screen, 'PDF Tools Hub, PDF Viewer Toolkit'),
  AppRouteSpec('imagesToPdf', AppRoutes.imagesToPdf, AppRouteKind.screen, 'Home Tools row, PDF Tools Hub'),
  AppRouteSpec('textToPdf', AppRoutes.textToPdf, AppRouteKind.screen, 'Home Tools row, PDF Tools Hub'),

  // QR
  AppRouteSpec('qrHistory', AppRoutes.qrHistory, AppRouteKind.screen, 'Camera QR mode history button'),
  AppRouteSpec('qrGenerator', AppRoutes.qrGenerator, AppRouteKind.screen, 'Drawer Tools -> QR Generator'),

  // Export, Backup, Import, Trash
  AppRouteSpec('export', AppRoutes.export, AppRouteKind.flowOnly, 'Gallery/deep-link Export host; app uses ExportSheet'),
  AppRouteSpec('exportSuccess', AppRoutes.exportSuccess, AppRouteKind.screen, 'ExportProgressDialog completion'),
  AppRouteSpec('backup', AppRoutes.backup, AppRouteKind.screen, 'Drawer Backup, Settings Cloud Sync, Account, LocalBackup'),
  AppRouteSpec('localBackup', AppRoutes.localBackup, AppRouteKind.screen, 'Settings Auto Local Backup, Storage, Import/Export'),
  AppRouteSpec('importExport', AppRoutes.importExport, AppRouteKind.screen, 'Settings Document Import and Export'),
  AppRouteSpec('trash', AppRoutes.trash, AppRouteKind.screen, 'Drawer Trash, Storage Empty trash'),

  // Settings, Security, Premium
  AppRouteSpec('settings', AppRoutes.settings, AppRouteKind.screen, 'Drawer Settings, Camera settings panel'),
  AppRouteSpec('themes', AppRoutes.themes, AppRouteKind.screen, 'Settings -> Accent Theme'),
  AppRouteSpec('premium', AppRoutes.premium, AppRouteKind.screen, 'Home PRO pill, Drawer Upgrade, Export/Theme/PDF gate'),
  AppRouteSpec('pdfSettings', AppRoutes.pdfSettings, AppRouteKind.screen, 'Settings -> PDF Settings'),
  AppRouteSpec('savedEmails', AppRoutes.savedEmails, AppRouteKind.screen, 'Settings Saved Emails, ToEmailSheet'),
  AppRouteSpec('appLanguage', AppRoutes.appLanguage, AppRouteKind.screen, 'Settings -> App Language'),
  AppRouteSpec('appLockSettings', AppRoutes.appLockSettings, AppRouteKind.screen, 'Settings -> Protect Document'),
  AppRouteSpec('pinSetup', AppRoutes.pinSetup, AppRouteKind.screen, 'AppLockSettings, DocumentOptions Lock, MultiSelect'),
  AppRouteSpec('pinVerify', AppRoutes.pinVerify, AppRouteKind.screen, 'AppLockSettings Turn Off / Change PIN, Locked doc'),
  AppRouteSpec('lock', AppRoutes.lock, AppRouteKind.flowOnly, 'AppLockGate global overlay & gallery lock preview'),

  // Support, Legal, Storage, Account
  AppRouteSpec('help', AppRoutes.help, AppRouteKind.screen, 'Drawer Other -> Help & FAQ'),
  AppRouteSpec('feedback', AppRoutes.feedback, AppRouteKind.screen, 'Drawer Contact Us, Settings Feedback, Help, About, Rate'),
  AppRouteSpec('about', AppRoutes.about, AppRouteKind.screen, 'Drawer About Us, Settings About'),
  AppRouteSpec('privacy', AppRoutes.privacy, AppRouteKind.screen, 'Settings, SignIn, Premium, About -> Privacy Policy'),
  AppRouteSpec('terms', AppRoutes.terms, AppRouteKind.screen, 'Settings, SignIn, Premium, About -> Terms'),
  AppRouteSpec('storage', AppRoutes.storage, AppRouteKind.screen, 'Settings -> Storage Usage'),
  AppRouteSpec('account', AppRoutes.account, AppRouteKind.screen, 'Drawer account header, Settings Account, BackupSync'),
  AppRouteSpec('deleteAccount', AppRoutes.deleteAccount, AppRouteKind.screen, 'Account Danger zone -> Delete account'),

  // Developer & Gallery
  AppRouteSpec('gallery', AppRoutes.gallery, AppRouteKind.devPreview, 'Debug-mode initial route (/dev/gallery)'),
  AppRouteSpec('components', AppRoutes.components, AppRouteKind.devPreview, 'Gallery components showcase'),
  AppRouteSpec('databaseDev', AppRoutes.databaseDev, AppRouteKind.devPreview, 'UI Gallery Developer tools card (debug/profile only)'),
  AppRouteSpec('libraryDev', AppRoutes.libraryDev, AppRouteKind.devPreview, 'UI Gallery Developer tools card (debug/profile only)'),
  AppRouteSpec('storageDev', AppRoutes.storageDev, AppRouteKind.devPreview, 'UI Gallery Developer tools card (debug/profile only)'),
  AppRouteSpec('scanLab', AppRoutes.scanLab, AppRouteKind.devPreview, 'UI Gallery Developer tools card (debug/profile only)'),
  AppRouteSpec('drawerSignedIn', AppRoutes.drawerSignedIn, AppRouteKind.devPreview, 'Gallery drawer signed-in preview'),
  AppRouteSpec('drawerSignedOut', AppRoutes.drawerSignedOut, AppRouteKind.devPreview, 'Gallery drawer signed-out preview'),
  AppRouteSpec('drawerToolsOther', AppRoutes.drawerToolsOther, AppRouteKind.devPreview, 'Gallery drawer expanded preview'),
];
