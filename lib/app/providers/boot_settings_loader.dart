import '../../core/database/database_opener.dart';
import '../../features/settings/domain/settings_keys.dart';

/// Reads [SettingKeys.firstFrameKeys] with one read-only query.
///
/// The app's own database handle still opens lazily after the first frame;
/// opening it here made cold starts about 20% slower.
Future<Map<String, String>> loadProductionBootSettings() =>
    DatabaseOpener.readSettingsReadOnly(SettingKeys.firstFrameKeys.toSet());
