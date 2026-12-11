import 'qr_payload.dart';

/// Saved item in the local mock QR scan & generation history.
class QrHistoryEntry {
  const QrHistoryEntry({
    required this.id,
    required this.rawPayload,
    required this.scannedLabel,
    this.isGenerated = false,
  });

  final String id;
  final String rawPayload;
  final String scannedLabel;
  final bool isGenerated;

  QrPayload get payload => parseQrPayload(rawPayload);
}
