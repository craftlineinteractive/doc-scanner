import '../../annotation/domain/annotation_palette.dart';
import '../../annotation/domain/normalized_point.dart';
import '../domain/saved_signature.dart';

/// Contract for loading and persisting saved signatures (in-memory for UI phase).
abstract class SignatureRepository {
  List<SavedSignature> loadInitial();
}

/// Default seeded repository with 2 hand-crafted vector signatures.
class MockSignatureRepository implements SignatureRepository {
  @override
  List<SavedSignature> loadInitial() => kMockSavedSignatures;
}

/// Empty repository used for the Empty State gallery preview.
class EmptySignatureRepository implements SignatureRepository {
  @override
  List<SavedSignature> loadInitial() => const <SavedSignature>[];
}

/// Two seeded realistic handwritten signature point sequences.
const List<SavedSignature> kMockSavedSignatures = <SavedSignature>[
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
