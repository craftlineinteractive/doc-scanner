import '../../core/database/database_opener.dart';
import '../../features/settings/domain/settings_keys.dart';

/// Reads [SettingKeys.firstFrameKeys] through the one production handle that
/// `productionOverrides` claims afterwards.
///
/// A slow open keeps that handle for the app. A failed open discards it, since
/// a lazily opened database replays its first error forever.
Future<Map<String, String>> loadProductionBootSettings() async {
  try {
    return await DatabaseOpener.preopenProduction().settingsDao.getMany(
      SettingKeys.firstFrameKeys,
    );
  } catch (_) {
    await DatabaseOpener.discardPreopened();
    rethrow;
  }
}
