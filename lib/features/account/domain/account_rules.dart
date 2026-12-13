/// Subscription plan shown on the Account screen.
enum AccountPlan {
  free('Free'),
  pro('Pro');

  const AccountPlan(this.label);

  final String label;
}

/// Account view model derived from the signed-in user and subscription status.
class AccountUser {
  const AccountUser({
    required this.name,
    required this.email,
    required this.plan,
  });

  final String name;
  final String email;
  final AccountPlan plan;
}

/// User-selected options for account deletion.
class DeleteAccountOptions {
  const DeleteAccountOptions({this.alsoDeleteDriveBackups = false});

  final bool alsoDeleteDriveBackups;

  DeleteAccountOptions copyWith({bool? alsoDeleteDriveBackups}) {
    return DeleteAccountOptions(
      alsoDeleteDriveBackups:
          alsoDeleteDriveBackups ?? this.alsoDeleteDriveBackups,
    );
  }
}

/// Returns true only when all confirmation gates are satisfied and no job is running.
bool canConfirmDeletion({
  required bool acknowledged,
  required bool reauthenticated,
  required bool inProgress,
}) {
  return acknowledged && reauthenticated && !inProgress;
}

/// Returns the ordered deletion step labels based on [options].
List<String> buildDeletionSteps(DeleteAccountOptions options) {
  return List<String>.unmodifiable(<String>[
    if (options.alsoDeleteDriveBackups)
      'Delete backups from your Google Drive',
    'Remove your account from our servers',
    'Remove your subscription record',
    'Sign out on this device',
  ]);
}

/// Returns true when the Play subscription cancellation warning banner is required.
bool subscriptionWarningNeeded(AccountPlan plan) => plan == AccountPlan.pro;

/// Interface for account sign-out and deletion; replaced by Supabase + Google SDK in Phase 2.
abstract class AccountRepository {
  Future<void> signOut();
  Future<void> deleteAccount(DeleteAccountOptions options);
}

class MockAccountRepository implements AccountRepository {
  const MockAccountRepository();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount(DeleteAccountOptions options) async {}
}
