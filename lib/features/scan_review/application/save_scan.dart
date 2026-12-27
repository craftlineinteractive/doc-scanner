import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/scan_document.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../camera/application/camera_settings.dart';
import '../../camera/application/camera_settings_provider.dart';
import '../../home/domain/library_types.dart';
import '../../settings/application/date_formatter_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../domain/document_namer.dart';
import '../domain/scan_saver.dart';
import 'scan_saver_provider.dart';
import 'scan_session_provider.dart';

/// Size of finished pages for the "Scan quality" setting.
FullSizeCap sizeForQuality(ScanQuality quality) => switch (quality) {
  ScanQuality.standard => FullSizeCap.standard,
  ScanQuality.high => FullSizeCap.high,
  ScanQuality.max => FullSizeCap.max,
};

/// How far a save is; `null` while none runs.
typedef SaveProgress = ({int done, int all});

/// Saves the scan that is open. One at a time: a second call while it runs
/// gives `null`.
class SaveScanNotifier extends Notifier<SaveProgress?> {
  @override
  SaveProgress? build() => null;

  Future<ScanDocument?> save({CancellationToken? cancel}) async {
    final ScanSaver? saver = ref.read(scanSaverProvider);
    if (state != null || saver == null) return null;
    final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
    final ScanSessionState scan = ref.read(scanSessionProvider);
    if (scan.pages.isEmpty) return null;
    state = (done: 0, all: scan.pageCount);
    final String id = IdGenerator().nextId();
    try {
      await session.markSaving(id);
      final ScanDocument saved = await saver.save(
        SaveRequest(
          id: id,
          name: scan.isNamed
              ? scan.docName
              : automaticDocumentName(
                  ref.read(settingsProvider).newDocNameFormat,
                  ref.read(clockProvider)(),
                  ref.read(appDateFormatterProvider),
                ),
          pages: scan.pages,
          folderId: scan.folderId,
          addTo: scan.addTo,
          size: sizeForQuality(ref.read(cameraSettingsProvider).scanQuality),
        ),
        cancel: cancel,
        onProgress: (int done, int all) {
          if (ref.mounted) state = (done: done, all: all);
        },
      );
      // Only now is the draft no longer the only copy.
      await session.discard();
      return saved;
    } on Object {
      await session.markSaving(null);
      rethrow;
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

final NotifierProvider<SaveScanNotifier, SaveProgress?> saveScanProvider =
    NotifierProvider<SaveScanNotifier, SaveProgress?>(SaveScanNotifier.new);
