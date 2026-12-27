import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/application/home_providers.dart';
import '../domain/scan_draft.dart';

/// Real [ScanDraftStore], overridden only in `productionOverrides`.
final Provider<ScanDraftStore?> productionScanDraftStoreProvider =
    Provider<ScanDraftStore?>((Ref ref) => null);

/// Store of the unfinished scan, or `null` for sample pages and plain tests.
final Provider<ScanDraftStore?> scanDraftStoreProvider =
    Provider<ScanDraftStore?>(
      (Ref ref) => ref.watch(libraryUseDemoModeProvider)
          ? null
          : ref.watch(productionScanDraftStoreProvider),
    );
