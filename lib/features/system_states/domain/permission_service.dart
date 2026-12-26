import '../../../core/errors/app_failure.dart';

/// Phone features the app may need the user's permission for.
enum AppPermission { camera, photos }

/// What the phone currently says about one permission. See the design spec
/// `L_W1_07_permissions_connectivity.md` for what each state means.
enum PermissionStatus {
  notAsked,
  notRequired,
  granted,
  limited,
  denied,
  permanentlyDenied,
  restricted;

  bool get isUsable =>
      this == PermissionStatus.granted ||
      this == PermissionStatus.limited ||
      this == PermissionStatus.notRequired;

  bool get isDenied =>
      this == PermissionStatus.denied ||
      this == PermissionStatus.permanentlyDenied ||
      this == PermissionStatus.restricted;

  /// Whether only the phone settings can change this.
  bool get needsSettings =>
      this == PermissionStatus.permanentlyDenied ||
      this == PermissionStatus.restricted;
}

/// Outcome of reading or requesting a permission.
sealed class PermissionResult {
  const PermissionResult();
}

final class PermissionKnown extends PermissionResult {
  const PermissionKnown(this.status);
  final PermissionStatus status;
}

/// The phone could not answer. Must never be treated as a grant.
final class PermissionFailed extends PermissionResult {
  const PermissionFailed(this.failure);
  final AppFailure failure;
}

/// Reads and requests runtime permissions.
abstract interface class PermissionService {
  /// Whether requests reach the phone. `false` for the in-memory version.
  bool get asksUser;

  /// Reads the current status without showing anything.
  Future<PermissionResult> status(AppPermission permission);

  /// Asks the user. Calls made while a request is open join that request.
  /// Never answers [PermissionStatus.notAsked].
  Future<PermissionResult> request(AppPermission permission);

  /// Opens this app's page in the phone settings.
  Future<bool> openSettings();

  /// Ends a request the phone dropped without answering, using the current
  /// status. Does nothing when no request is open.
  Future<void> settlePendingRequest();
}

/// Permission answers held in memory, for demo mode and tests.
class InMemoryPermissionService implements PermissionService {
  InMemoryPermissionService({
    Map<AppPermission, PermissionStatus> initial =
        const <AppPermission, PermissionStatus>{},
    this.answer = PermissionStatus.granted,
  }) : _statuses = <AppPermission, PermissionStatus>{...initial};

  final Map<AppPermission, PermissionStatus> _statuses;

  /// What the next request answers.
  PermissionStatus answer;

  @override
  bool get asksUser => false;

  PermissionStatus _read(AppPermission permission) =>
      _statuses[permission] ?? PermissionStatus.notAsked;

  @override
  Future<PermissionResult> status(AppPermission permission) async =>
      PermissionKnown(_read(permission));

  @override
  Future<PermissionResult> request(AppPermission permission) async {
    final PermissionStatus now = _read(permission);
    if (!now.isUsable && !now.needsSettings) _statuses[permission] = answer;
    return PermissionKnown(_read(permission));
  }

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<void> settlePendingRequest() async {}
}
