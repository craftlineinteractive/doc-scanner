/// Asset path constants used throughout the app.
class AppAssets {
  AppAssets._();

  static const String iconsDir = 'assets/icons';
  static const String imagesDir = 'assets/images';
  static const String mockDir = 'assets/mock';
  static const String fontsDir = 'assets/fonts';

  /// The app icon artwork, built by `tool/generate_app_icons.py`.
  static const String appLogo = '$imagesDir/app_logo.png';

  static const List<String> allAssets = <String>[appLogo];
}
