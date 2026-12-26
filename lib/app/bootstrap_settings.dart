/// Longest the first frame waits for stored settings.
const Duration kBootSettingsTimeout = Duration(seconds: 1);

/// Reads the stored first-frame settings before `runApp`.
typedef BootstrapSettingsLoader = Future<Map<String, String>> Function();

/// First-frame settings, or the fact that they could not be read in time.
class BootSettings {
  const BootSettings({
    this.values = const <String, String>{},
    this.readFailed = false,
  });

  /// Stored key -> value pairs; a missing key was never saved.
  final Map<String, String> values;

  /// True when reading failed or timed out, so "missing" proves nothing.
  final bool readFailed;
}

/// Runs [loader] for at most [timeout] and never throws. Callers log the error
/// passed to [onError] by type only.
Future<BootSettings> readBootSettings(
  BootstrapSettingsLoader loader, {
  Duration timeout = kBootSettingsTimeout,
  void Function(Object error)? onError,
}) async {
  try {
    return BootSettings(values: await loader().timeout(timeout));
  } catch (error) {
    onError?.call(error);
    return const BootSettings(readFailed: true);
  }
}
