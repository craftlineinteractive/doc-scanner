/// Static route path constants for all screens in Doc Scanner.
class AppRoutes {
  AppRoutes._();

  // First-run & global search routes
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String permissions = '/permissions';
  static const String signIn = '/sign-in';
  static const String search = '/search';

  // Primary navigation routes
  static const String home = '/home';
  static const String homeEmpty = '/home/empty';
  static const String folderDetail = '/folders/:id';
  static String folderDetailPath(String id) => '/folders/$id';
  static const String camera = '/camera';
  static const String adjust = '/scan/adjust';
  static const String adjustShort = '/adjust';
  static const String reviewScan = '/scan/review';
  static const String reviewScanShort = '/review-scan';
  static const String arrangePages = '/scan/arrange';
  static const String arrangePagesShort = '/arrange-pages';
  static const String postScanViewer = '/viewer/post-scan';
  static const String savedViewer = '/viewer/saved';
  static const String pageManager = '/viewer/pages';
  static const String pageManagerShort = '/page-manager';
  static const String pdfViewer = '/pdf/viewer';
  static const String ocrResult = '/ocr/result';
  static const String ocrLanguages = '/ocr/languages';
  static const String trash = '/trash';
  static const String settings = '/settings';
  static const String themes = '/themes';
  static const String premium = '/premium';
  static const String export = '/export';
  static const String exportSuccess = '/export/success';
  static const String backup = '/backup';
  static const String localBackup = '/backup/local';
  static const String importExport = '/import-export';
  static const String qrHistory = '/qr/history';
  static const String qrGenerator = '/qr/generator';
  static const String signatures = '/signatures';
  static const String signPlacement = '/signatures/place';
  static const String annotate = '/annotate';
  static const String watermark = '/watermark';
  static const String pdfToolsHub = '/pdf-tools';
  static const String mergePdf = '/pdf-tools/merge';
  static const String splitPdf = '/pdf-tools/split';
  static const String compressPdf = '/pdf-tools/compress';
  static const String pdfPageSize = '/pdf-tools/page-size';
  static const String pdfPages = '/pdf-tools/pages';
  static const String imagesToPdf = '/pdf-tools/images-to-pdf';
  static const String textToPdf = '/pdf-tools/text-to-pdf';
  static const String manageTags = '/tags';
  static const String favourites = '/favourites';
  static const String allDocuments = '/documents';
  static const String pdfSettings = '/settings/pdf';
  static const String savedEmails = '/settings/emails';
  static const String appLanguage = '/settings/language';
  static const String appLockSettings = '/settings/app-lock';
  static const String pinSetup = '/app-lock/setup';
  static const String lock = '/app-lock/lock';
  static const String help = '/help';
  static const String feedback = '/feedback';
  static const String about = '/about';
  static const String privacy = '/legal/privacy';
  static const String terms = '/legal/terms';
  static const String storage = '/storage';
  static const String account = '/account';
  static const String deleteAccount = '/account/delete';
  static const String pinVerify = '/app-lock/verify';

  // Developer & preview routes
  static const String gallery = '/dev/gallery';
  static const String components = '/dev/components';
  static const String databaseDev = '/dev/database';
  static const String libraryDev = '/dev/library';
  static const String storageDev = '/dev/storage';
  static const String scanLab = '/dev/scan-lab';
  static const String drawerSignedIn = '/drawer/signed-in';
  static const String drawerSignedOut = '/drawer/signed-out';
  static const String drawerToolsOther = '/drawer/tools-other';
}
