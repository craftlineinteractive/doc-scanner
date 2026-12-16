import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    versionName: AppConfig.versionName,
    buildNumber: AppConfig.buildNumber,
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

/// Provides application version and build number resolved during [bootstrap].
final Provider<AppVersionInfo> appVersionProvider = Provider<AppVersionInfo>(
  (Ref ref) => AppVersionInfo.fallback(),
);
