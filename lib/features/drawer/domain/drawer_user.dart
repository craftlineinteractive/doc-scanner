/// Model representing the currently signed-in Google Drive user for the drawer.
class DrawerUser {
  const DrawerUser({
    required this.name,
    required this.email,
    this.avatarUrl,
    this.backupSizeMb = 589,
    this.isSynced = true,
  });

  final String name;
  final String email;
  final String? avatarUrl;
  final int backupSizeMb;
  final bool isSynced;

  /// Default baseline authenticated user profile.
  static const DrawerUser mockUser = DrawerUser(
    name: 'Alex Morgan',
    email: 'alex.morgan@example.com',
    backupSizeMb: 589,
    isSynced: true,
  );
}
