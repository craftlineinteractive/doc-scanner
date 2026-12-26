import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import 'flash_mode.dart';

/// State notifier managing the active [FlashMode].
class FlashModeNotifier extends Notifier<FlashMode> {
  @override
  FlashMode build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeFlashMode();
  }

  /// Cycle flash state directly through: Off -> On -> Auto -> Off.
  void cycle() {
    final FlashMode next = switch (state) {
      FlashMode.off => FlashMode.on,
      FlashMode.on => FlashMode.auto,
      FlashMode.auto => FlashMode.off,
    };
    state = next;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraFlashMode,
          SettingsCodec.writeEnum(next, SettingsUiCodec.flashModeToKey),
          debounce: kSliderDebounceDuration,
        );
  }

  /// Directly set a specific [FlashMode].
  void setMode(FlashMode mode) {
    state = mode;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraFlashMode,
          SettingsCodec.writeEnum(mode, SettingsUiCodec.flashModeToKey),
        );
  }
}

/// Provider exposing the current [FlashMode].
final NotifierProvider<FlashModeNotifier, FlashMode> flashModeProvider =
    NotifierProvider<FlashModeNotifier, FlashMode>(FlashModeNotifier.new);
