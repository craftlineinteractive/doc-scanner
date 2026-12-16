import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../constants/app_config.dart';

/// Immutable application version metadata resolved at startup.
class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.buildNumber,
    this.isFallback = false,
  });

  /// Returns static fallback values when platform package info is unavailable.
  factory AppVersionInfo.fallback() => const AppVersionInfo(
    versionName: AppConfig.fallbackVersionName,
    buildNumber: AppConfig.fallbackBuildNumber,
    isFallback: true,
  );

  final String versionName;
  final String buildNumber;
  final bool isFallback;

  String get formattedVersion => 'Version $versionName ($buildNumber)';

  @override
  bool operator ==(Object other) {
    return other is AppVersionInfo &&
        other.versionName == versionName &&
        other.buildNumber == buildNumber &&
        other.isFallback == isFallback;
  }

  @override
  int get hashCode => Object.hash(versionName, buildNumber, isFallback);
}

/// Reads version and build metadata from the underlying platform package info.
Future<AppVersionInfo> loadPlatformAppVersion() async {
  final PackageInfo info = await PackageInfo.fromPlatform();
  final String version = info.version.trim().isEmpty
      ? AppConfig.fallbackVersionName
      : info.version.trim();
  final String build = info.buildNumber.trim().isEmpty
      ? AppConfig.fallbackBuildNumber
      : info.buildNumber.trim();
  return AppVersionInfo(versionName: version, buildNumber: build);
}

/// Provides application version and build number resolved during [bootstrap].
final Provider<AppVersionInfo> appVersionProvider = Provider<AppVersionInfo>(
  (Ref ref) => AppVersionInfo.fallback(),
);
