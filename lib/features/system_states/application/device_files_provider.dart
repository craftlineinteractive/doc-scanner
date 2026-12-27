import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/device_files.dart';
import '../../home/application/home_providers.dart';

/// Real [DeviceFiles], overridden only in `productionOverrides`.
final Provider<DeviceFiles?> productionDeviceFilesProvider =
    Provider<DeviceFiles?>((Ref ref) => null);

/// Pickers, sharing and storing outside the app, or `null` in demo mode.
final Provider<DeviceFiles?> deviceFilesProvider = Provider<DeviceFiles?>(
  (Ref ref) => ref.watch(libraryUseDemoModeProvider)
      ? null
      : ref.watch(productionDeviceFilesProvider),
);

/// What went wrong, for the user.
String deviceFilesMessage(DeviceFilesProblem problem) => switch (problem) {
  DeviceFilesProblem.noApp => 'No app on this phone can do this',
  DeviceFilesProblem.denied => 'Access was not allowed',
  DeviceFilesProblem.tooLarge => 'This is too large',
  DeviceFilesProblem.full =>
    'Storage full: free up some space, then try again',
  DeviceFilesProblem.unreadable => 'The file cannot be read',
  DeviceFilesProblem.unsupported =>
    'This Android version cannot do this. Use Share instead',
  DeviceFilesProblem.busy => 'Another window is still open',
  DeviceFilesProblem.failed => 'This did not work. Try again',
};
