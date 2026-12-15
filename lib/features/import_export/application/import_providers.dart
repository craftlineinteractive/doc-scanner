import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/import_rules.dart';

/// Provider supplying importable file candidates (empty in production).
final Provider<ImportRepository> importRepositoryProvider =
    Provider<ImportRepository>((Ref ref) => const EmptyImportRepository());
