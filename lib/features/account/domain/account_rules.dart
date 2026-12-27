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

/// Signing out ends the connection to Google Drive. There is no server behind
/// the app and no account of its own; documents stay on the phone.
abstract class AccountRepository {
  Future<void> signOut();
}

class MockAccountRepository implements AccountRepository {
  const MockAccountRepository();

  @override
  Future<void> signOut() async {}
}
