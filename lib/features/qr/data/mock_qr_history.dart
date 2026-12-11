import '../domain/qr_history_entry.dart';
import '../domain/qr_history_repository.dart';

/// Mock payloads cycled when tapping "Auto Detect" in Camera QR Scanner mode.
const List<String> kMockQrScannerPayloads = <String>[
  'https://docscanner.app/share/rent-agreement-2026',
  'WIFI:T:WPA;S:DocScanner_Studio;P:ScanFast2026!;H:false;;',
  'BEGIN:VCARD\nVERSION:3.0\nFN:Aarav Mehta\nORG:Doc Scanner Global\nTEL;TYPE=CELL:+1 415 555 0198\nEMAIL:aarav@docscanner.app\nEND:VCARD',
  'Invoice #INV-2026-091 — Payable within 30 days to Doc Scanner Global.',
];

/// Mock repository returning 6 seeded QR scan history items across all 4 types.
class MockQrHistoryRepository implements QrHistoryRepository {
  @override
  List<QrHistoryEntry> loadInitial() => const <QrHistoryEntry>[
    QrHistoryEntry(
      id: 'qr_1',
      rawPayload: 'https://docscanner.app/verify/DOC-2026-08',
      scannedLabel: 'Today, 2:14 PM',
    ),
    QrHistoryEntry(
      id: 'qr_2',
      rawPayload: 'WIFI:T:WPA;S:Craftline_5G;P:StudioPass#99;H:false;;',
      scannedLabel: 'Today, 11:05 AM',
    ),
    QrHistoryEntry(
      id: 'qr_3',
      rawPayload:
          'BEGIN:VCARD\nVERSION:3.0\nFN:Priya Nair\nORG:Craftline Design\nTEL;TYPE=CELL:+91 98201 55410\nEMAIL:priya@craftline.co\nEND:VCARD',
      scannedLabel: 'Yesterday, 6:40 PM',
    ),
    QrHistoryEntry(
      id: 'qr_4',
      rawPayload:
          'Tracking ID: DLX-90421-IN • Courier pickup scheduled between 2 PM and 5 PM.',
      scannedLabel: 'Yesterday, 1:18 PM',
    ),
    QrHistoryEntry(
      id: 'qr_5',
      rawPayload: 'https://irs.gov/pub/irs-pdf/fw9.pdf',
      scannedLabel: '2 Nov 2026',
    ),
    QrHistoryEntry(
      id: 'qr_6',
      rawPayload: 'WIFI:T:nopass;S:Guest_Lobby;P:;H:false;;',
      scannedLabel: '30 Oct 2026',
    ),
  ];
}

/// Empty repository used for gallery empty-state previews.
class EmptyQrHistoryRepository implements QrHistoryRepository {
  @override
  List<QrHistoryEntry> loadInitial() => const <QrHistoryEntry>[];
}
