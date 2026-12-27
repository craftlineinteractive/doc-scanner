import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import 'camera_settings.dart';

/// State notifier managing all camera viewfinder and capture settings.
class CameraSettingsNotifier extends Notifier<CameraSettings> {
  @override
  CameraSettings build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeCameraSettings();
  }

  void toggleCaptureSound() => setCaptureSound(!state.captureSound);

  void setCaptureSound(bool value) {
    state = state.copyWith(captureSound: value);
    ref.read(settingsProvider.notifier).applySyncedCaptureSound(value);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraCaptureSound,
          SettingsCodec.writeBool(value),
        );
  }

  /// Syncs capture sound from [SettingsNotifier] without scheduling duplicate write.
  void applySyncedCaptureSound(bool value) {
    state = state.copyWith(captureSound: value);
  }

  void toggleFocusSound() {
    final bool next = !state.focusSound;
    state = state.copyWith(focusSound: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraFocusSound,
          SettingsCodec.writeBool(next),
        );
  }

  void toggleAutoCrop() {
    final bool next = !state.autoCrop;
    state = state.copyWith(autoCrop: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraAutoCrop,
          SettingsCodec.writeBool(next),
        );
  }

  void toggleSpiritLevel() {
    final bool next = !state.spiritLevel;
    state = state.copyWith(spiritLevel: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraSpiritLevel,
          SettingsCodec.writeBool(next),
        );
  }

  void toggleGrid() {
    final bool next = !state.gridEnabled;
    state = state.copyWith(gridEnabled: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraGridEnabled,
          SettingsCodec.writeBool(next),
        );
  }

  void setScanQuality(ScanQuality quality) {
    state = state.copyWith(scanQuality: quality);
    final shared = SettingsUiCodec.settingsQualityFromCamera(quality);
    ref.read(settingsProvider.notifier).applySyncedScanQuality(shared);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.documentScanQuality,
          SettingsCodec.writeEnum(shared, SettingsCodec.scanQualityToKey),
        );
  }

  /// Syncs scan quality from [SettingsNotifier] without scheduling duplicate write.
  void applySyncedScanQuality(ScanQuality quality) {
    state = state.copyWith(scanQuality: quality);
  }

  /// Cycle image rotation setting: Auto -> Portrait -> Landscape -> Auto.
  void cycleImageRotation() {
    const rotations = <String>['Auto', 'Portrait', 'Landscape'];
    final currentIndex = rotations.indexOf(state.imageRotation);
    final nextIndex = (currentIndex + 1) % rotations.length;
    final String next = rotations[nextIndex];
    state = state.copyWith(imageRotation: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraImageRotation,
          SettingsCodec.imageRotationLabelToKey[next] ?? 'auto',
          debounce: kSliderDebounceDuration,
        );
  }

  /// Cycle auto capture delay: Off (0) -> 1 sec -> 2 sec -> 3 sec -> 5 sec -> Off.
  void cycleAutoCaptureSeconds() {
    const delays = <int>[0, 1, 2, 3, 5];
    final currentIndex = delays.indexOf(state.autoCaptureSeconds);
    final nextIndex = (currentIndex + 1) % delays.length;
    final int next = delays[nextIndex];
    state = state.copyWith(autoCaptureSeconds: next);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraAutoCaptureSeconds,
          SettingsCodec.writeInt(next),
          debounce: kSliderDebounceDuration,
        );
  }

  /// Automatic or by hand. Automatic needs a waiting time.
  void setAuto(bool value) {
    state = state.copyWith(isAuto: value);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.cameraIsAuto,
          SettingsCodec.writeBool(value),
        );
    if (value && state.autoCaptureSeconds == 0) {
      state = state.copyWith(autoCaptureSeconds: 2);
      ref
          .read(settingsCoordinatorProvider)
          .scheduleWrite(
            SettingKeys.cameraAutoCaptureSeconds,
            SettingsCodec.writeInt(2),
          );
    }
  }

  void setColorFilter(String filter) {
    state = state.copyWith(colorFilter: filter);
    ref.read(settingsProvider.notifier).applySyncedColorFilter(filter);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.documentDefaultColorFilter,
          SettingsCodec.colorFilterLabelToKey[filter] ?? 'vivid_light',
        );
  }

  /// Syncs color filter from [SettingsNotifier] without scheduling duplicate write.
  void applySyncedColorFilter(String filter) {
    state = state.copyWith(colorFilter: filter);
  }
}

/// Provider exposing current [CameraSettings].
final NotifierProvider<CameraSettingsNotifier, CameraSettings>
cameraSettingsProvider =
    NotifierProvider<CameraSettingsNotifier, CameraSettings>(
      CameraSettingsNotifier.new,
    );
