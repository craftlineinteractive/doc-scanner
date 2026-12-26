import 'qr_payload.dart';

/// Saved item in the local mock QR scan & generation history.
class QrHistoryEntry {
  const QrHistoryEntry({
    required this.id,
    required this.rawPayload,
    this.scannedLabel = '',
    this.scannedAt,
    this.isGenerated = false,
  });

  final String id;
  final String rawPayload;

  /// Shown only when [scannedAt] is unknown.
  final String scannedLabel;
  final DateTime? scannedAt;
  final bool isGenerated;

  QrPayload get payload => parseQrPayload(rawPayload);
}
