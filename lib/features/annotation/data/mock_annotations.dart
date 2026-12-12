import '../domain/annotation.dart';
import '../domain/annotation_palette.dart';
import '../domain/normalized_point.dart';

/// Seeded normalized mock annotations used by gallery previews and M15 tests.
class MockAnnotations {
  MockAnnotations._();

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
