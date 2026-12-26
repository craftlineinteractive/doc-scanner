import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/application/home_providers.dart';
import '../domain/permission_service.dart';

/// Real [PermissionService], overridden only in `productionOverrides`.
final Provider<PermissionService?> productionPermissionServiceProvider =
    Provider<PermissionService?>((Ref ref) => null);

/// Active [PermissionService]: in memory for demo mode and plain tests.
final Provider<PermissionService> permissionServiceProvider =
    Provider<PermissionService>((Ref ref) {
      if (!ref.watch(libraryUseDemoModeProvider)) {
        final PermissionService? real = ref.watch(
          productionPermissionServiceProvider,
        );
        if (real != null) return real;
      }
      return InMemoryPermissionService();
    });
