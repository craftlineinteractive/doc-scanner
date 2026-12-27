import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../drawer/application/drawer_providers.dart';
import '../../drawer/domain/drawer_user.dart';
import '../../export/application/export_options_provider.dart';
import '../domain/account_rules.dart';

final accountRepositoryProvider = Provider<AccountRepository>((Ref ref) {
  return const MockAccountRepository();
});

final accountUserProvider = Provider<AccountUser?>((Ref ref) {
  final DrawerUser? user = ref.watch(drawerUserProvider);
  if (user == null) return null;
  final bool isPro = ref.watch(isPremiumProvider);
  return AccountUser(
    name: user.name,
    email: user.email,
    plan: isPro ? AccountPlan.pro : AccountPlan.free,
  );
});
