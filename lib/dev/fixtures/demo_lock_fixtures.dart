import '../../features/drawer/application/drawer_providers.dart';
import '../../features/drawer/domain/drawer_user.dart';

/// Gallery/test-only preview PIN; production PIN vault always starts empty.
const String kDemoPreviewPin = '2468';

/// Gallery preview document title shown on the locked-document unlock gate.
const String kDemoLockedDocTitle = 'Rent_Agreement_2026';

/// Signed-in drawer notifier used when demo mode is active.
class DemoSignedInDrawerUserNotifier extends DrawerUserNotifier {
  @override
  DrawerUser? build() => DrawerUser.mockUser;
}
