/// Application metadata and placeholder release configuration.
///
/// The logic phase replaces [versionName] and [buildNumber] with
/// `package_info_plus` values and replaces all placeholder URLs, emails,
/// developer name, and effective dates with production values before release.
abstract final class AppConfig {
  static const String appName = 'Doc Scanner';

  /// Logic phase: read dynamically via `package_info_plus`.
  static const String versionName = '1.0.0';

  /// Logic phase: read dynamically via `package_info_plus`.
  static const String buildNumber = '1';

  static const String packageId = 'com.craftlineinteractive.docscanner';

  /// PLACEHOLDER derived from [packageId]. Confirm legal entity before release.
  static const String developerName = 'Craftline Interactive';
  static const bool developerNameIsPlaceholder = true;

  static const int copyrightYear = 2026;

  /// PLACEHOLDER support address. Replace before release.
  static const String supportEmail = 'support@example.com';

  /// PLACEHOLDER URLs. Replace with production domain before release.
  static const String websiteUrl = 'https://example.com/docscanner';
  static const String privacyPolicyUrl = 'https://example.com/docscanner/privacy';
  static const String termsUrl = 'https://example.com/docscanner/terms';

  static const String storeUrl =
      'https://play.google.com/store/apps/details?id=$packageId';

  /// PLACEHOLDER effective date for legal drafts.
  static const String legalEffectiveDate = '[Effective date]';
}
