import '../../features/annotation/domain/annotation.dart';
import '../../features/annotation/domain/annotation_palette.dart';
import '../../features/annotation/domain/normalized_point.dart';
import '../../features/qr/domain/qr_history_entry.dart';
import '../../features/qr/domain/qr_history_repository.dart';
import '../../features/signature/domain/saved_signature.dart';
import '../../features/signature/domain/signature_repository.dart';

/// Demo payloads cycled when tapping "Auto Detect" in Camera QR Scanner mode.
const List<String> kDemoQrScannerPayloads = <String>[
  'https://docscanner.app/share/rent-agreement-2026',
  'WIFI:T:WPA;S:DocScanner_Studio;P:ScanFast2026!;H:false;;',
  'BEGIN:VCARD\nVERSION:3.0\nFN:Sam Taylor\nORG:Doc Scanner Global\nTEL;TYPE=CELL:+1 415 555 0198\nEMAIL:sam.taylor@example.com\nEND:VCARD',
  'Invoice #INV-2026-091 — Payable within 30 days to Doc Scanner Global.',
];

class DemoQrHistoryRepository implements QrHistoryRepository {
  const DemoQrHistoryRepository();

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
          'BEGIN:VCARD\nVERSION:3.0\nFN:Jordan Lee\nORG:Craftline Design\nTEL;TYPE=CELL:+1 415 555 0142\nEMAIL:jordan.lee@example.com\nEND:VCARD',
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

class DemoSignatureRepository implements SignatureRepository {
  const DemoSignatureRepository();

  @override
  List<SavedSignature> loadInitial() => kDemoSavedSignatures;
}

const List<SavedSignature> kDemoSavedSignatures = <SavedSignature>[
  SavedSignature(
    id: 'sig_1',
    name: 'Signature 1',
    aspectRatio: 0.42,
    colorKey: AnnotationPalette.inkKey,
    widthNorm: 0.026,
    createdLabel: 'Created 10 Oct 2026',
    strokes: <List<NormalizedPoint>>[
      <NormalizedPoint>[
        NormalizedPoint(0.06, 0.72),
        NormalizedPoint(0.11, 0.28),
        NormalizedPoint(0.18, 0.14),
        NormalizedPoint(0.24, 0.24),
        NormalizedPoint(0.16, 0.48),
        NormalizedPoint(0.12, 0.68),
        NormalizedPoint(0.22, 0.56),
        NormalizedPoint(0.28, 0.44),
        NormalizedPoint(0.32, 0.64),
        NormalizedPoint(0.39, 0.46),
        NormalizedPoint(0.45, 0.62),
        NormalizedPoint(0.52, 0.38),
        NormalizedPoint(0.58, 0.60),
        NormalizedPoint(0.66, 0.48),
        NormalizedPoint(0.76, 0.54),
        NormalizedPoint(0.88, 0.46),
      ],
      <NormalizedPoint>[
        NormalizedPoint(0.14, 0.82),
        NormalizedPoint(0.44, 0.78),
        NormalizedPoint(0.82, 0.74),
        NormalizedPoint(0.94, 0.72),
      ],
    ],
  ),
  SavedSignature(
    id: 'sig_2',
    name: 'Initials',
    aspectRatio: 0.46,
    colorKey: AnnotationPalette.blueKey,
    widthNorm: 0.028,
    createdLabel: 'Created 04 Oct 2026',
    strokes: <List<NormalizedPoint>>[
      <NormalizedPoint>[
        NormalizedPoint(0.14, 0.86),
        NormalizedPoint(0.20, 0.18),
        NormalizedPoint(0.38, 0.14),
        NormalizedPoint(0.42, 0.34),
        NormalizedPoint(0.22, 0.46),
      ],
      <NormalizedPoint>[
        NormalizedPoint(0.54, 0.84),
        NormalizedPoint(0.60, 0.18),
        NormalizedPoint(0.78, 0.16),
        NormalizedPoint(0.82, 0.36),
        NormalizedPoint(0.62, 0.48),
      ],
    ],
  ),
];

/// Seeded normalized annotations used by gallery previews and M15 tests.
class DemoAnnotations {
  DemoAnnotations._();

  static const StrokeAnnotation samplePenStroke = StrokeAnnotation(
    id: 'mock_pen_1',
    tool: StrokeTool.pen,
    colorKey: AnnotationPalette.blueKey,
    widthNorm: 0.010,
    points: <NormalizedPoint>[
      NormalizedPoint(0.16, 0.24),
      NormalizedPoint(0.28, 0.23),
      NormalizedPoint(0.45, 0.24),
      NormalizedPoint(0.62, 0.235),
    ],
  );

  static const StrokeAnnotation samplePenUnderline = StrokeAnnotation(
    id: 'mock_pen_2',
    tool: StrokeTool.pen,
    colorKey: AnnotationPalette.redKey,
    widthNorm: 0.008,
    points: <NormalizedPoint>[
      NormalizedPoint(0.18, 0.42),
      NormalizedPoint(0.42, 0.42),
      NormalizedPoint(0.68, 0.415),
    ],
  );

  static const StrokeAnnotation sampleHighlight = StrokeAnnotation(
    id: 'mock_hl_1',
    tool: StrokeTool.highlighter,
    colorKey: AnnotationPalette.yellowKey,
    widthNorm: 0.048,
    points: <NormalizedPoint>[
      NormalizedPoint(0.14, 0.34),
      NormalizedPoint(0.48, 0.34),
      NormalizedPoint(0.82, 0.34),
    ],
  );

  static const TextAnnotation sampleText = TextAnnotation(
    id: 'mock_txt_1',
    text: 'Approved for Q3 Review',
    colorKey: AnnotationPalette.blueKey,
    sizeNorm: 0.044,
    center: NormalizedPoint(0.50, 0.56),
  );

  static const ShapeAnnotation sampleRectangle = ShapeAnnotation(
    id: 'mock_shape_rect',
    kind: ShapeKind.rectangle,
    colorKey: AnnotationPalette.redKey,
    widthNorm: 0.010,
    from: NormalizedPoint(0.14, 0.18),
    to: NormalizedPoint(0.56, 0.36),
  );

  static const ShapeAnnotation sampleArrow = ShapeAnnotation(
    id: 'mock_shape_arrow',
    kind: ShapeKind.arrow,
    colorKey: AnnotationPalette.blueKey,
    widthNorm: 0.010,
    from: NormalizedPoint(0.64, 0.62),
    to: NormalizedPoint(0.36, 0.38),
  );

  static const StrokeAnnotation sampleWhiteout = StrokeAnnotation(
    id: 'mock_whiteout_1',
    tool: StrokeTool.whiteout,
    colorKey: AnnotationPalette.inkKey,
    widthNorm: 0.055,
    points: <NormalizedPoint>[
      NormalizedPoint(0.24, 0.48),
      NormalizedPoint(0.52, 0.48),
      NormalizedPoint(0.74, 0.48),
    ],
  );

  static const SignatureAnnotation sampleSignature = SignatureAnnotation(
    id: 'mock_sig_placed_1',
    signatureId: 'sig_1',
    center: NormalizedPoint(0.70, 0.78),
    widthNorm: 0.34,
    aspectRatio: 0.42,
  );

  static const List<Annotation> penPreview = <Annotation>[
    samplePenStroke,
    samplePenUnderline,
  ];

  static const List<Annotation> highlighterPreview = <Annotation>[
    sampleHighlight,
  ];

  static const List<Annotation> shapesPreview = <Annotation>[
    sampleRectangle,
    sampleArrow,
  ];

  static const List<Annotation> whiteoutPreview = <Annotation>[
    samplePenStroke,
    sampleWhiteout,
  ];

  static const List<Annotation> selectTextPreview = <Annotation>[sampleText];

  static const List<Annotation> viewerOverlayPreview = <Annotation>[
    sampleHighlight,
    samplePenStroke,
    sampleText,
    sampleSignature,
  ];
}
