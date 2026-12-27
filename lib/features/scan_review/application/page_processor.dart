import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/scan_engine_provider.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../camera/application/camera_settings_provider.dart';
import '../domain/scan_page.dart';
import 'page_photo_provider.dart';
import 'scan_draft_provider.dart';
import 'scan_session_provider.dart';

/// Quarter turns that bring a page into the chosen position.
int turnsForSetting(String rotation, double aspect) => switch (rotation) {
  'Portrait' => aspect > 1 ? 1 : 0,
  'Landscape' => aspect < 1 ? 1 : 0,
  _ => 0,
};

/// Finds the page in every new photo, one after the other, while the user goes
/// on. Screens that show pages watch this; it stops with the last of them.
///
/// Only settings are stored. A page that cannot be read stays as it is and
/// shows its problem where it is opened.
final Provider<void> pageProcessorProvider = Provider.autoDispose<void>((
  Ref ref,
) {
  if (ref.watch(scanDraftStoreProvider) == null) return;
  final Set<Object> tried = <Object>{};
  ScanTask<Object>? work;
  bool isBusy = false;

  ScanPage? next() {
    for (final ScanPage p in ref.read(scanSessionProvider).pages) {
      if (p.photo != null &&
          p.photo!.degrees == null &&
          !tried.contains((p.id, p.photo!.corners))) {
        return p;
      }
    }
    return null;
  }

  Future<void> run() async {
    if (isBusy) return;
    isBusy = true;
    try {
      while (ref.mounted) {
        final ScanPage? page = next();
        if (page == null) return;
        tried.add((page.id, page.photo!.corners));
        try {
          final ScanEngine engine = ref.read(scanEngineProvider);
          List<PagePoint>? corners = page.photo!.corners;
          if (corners == null) {
            final ScanTask<EdgeFinding> edges = engine.findEdges(
              EdgeRequest(
                source: ImageSource.file(page.photo!.path),
                priority: ScanPriority.background,
              ),
            );
            work = edges;
            corners = (await edges.result).edges.corners;
            if (!ref.mounted) return;
          }
          final ScanTask<FlatPage> flat = engine.flatten(
            flattenRequestFor(
              page,
              page.photo!,
              corners,
              priority: ScanPriority.background,
            ),
          );
          work = flat;
          final FlatPage done = await flat.result;
          if (!ref.mounted) return;
          ref
              .read(scanSessionProvider.notifier)
              .completePhoto(
                page.id,
                before: page.photo!.corners,
                corners: corners,
                degrees: done.degrees,
                extraTurns: page.rotationQuarterTurns != 0
                    ? 0
                    : turnsForSetting(
                        ref.read(cameraSettingsProvider).imageRotation,
                        done.width / done.height,
                      ),
              );
        } on ScanException {
          // Shown when the page is opened.
        }
      }
    } finally {
      isBusy = false;
    }
  }

  ref.onDispose(() => work?.cancel());
  ref.listen<ScanSessionState>(
    scanSessionProvider,
    (_, _) => unawaited(run()),
    fireImmediately: true,
  );
});
