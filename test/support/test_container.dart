import 'package:docscanner/core/config/app_version_info.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/dev/fixtures/demo_overrides.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'fake_logger.dart';

/// Builds a [ProviderContainer] pre-configured with common test overrides.
///
/// Set [withDemo] to true to layer the UI demo fixtures underneath explicit
/// [overrides]. Pass [fixedNow], [versionInfo], or [logger] to control time,
/// platform version reporting, and log inspection cleanly in unit tests.
ProviderContainer createContainer({
  List<Override> overrides = const <Override>[],
  bool withDemo = false,
  DateTime? fixedNow,
  AppVersionInfo? versionInfo,
  FakeLogger? logger,
}) {
  return ProviderContainer(
    overrides: <Override>[
      if (withDemo) ...demoOverrides(),
      if (fixedNow != null) clockProvider.overrideWithValue(() => fixedNow),
      if (versionInfo != null) appVersionProvider.overrideWithValue(versionInfo),
      if (logger != null) appLoggerProvider.overrideWithValue(logger),
      ...overrides,
    ],
  );
}
