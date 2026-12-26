import 'dart:math' as math;
import '../../annotation/domain/normalized_point.dart';

/// Maximum number of signatures stored in the saved library.
const int kMaxSavedSignatures = 5;

/// Thickness presets offered on the signature drawing pad.
enum SignatureThickness {
  thin(label: 'Thin', widthNorm: 0.016),
  medium(label: 'Medium', widthNorm: 0.026),
  bold(label: 'Bold', widthNorm: 0.038);

  const SignatureThickness({required this.label, required this.widthNorm});

  final String label;
  final double widthNorm;
}

/// Target page selection modes when placing a signature on a document.
enum SignatureTargetMode {
  thisPage('This page'),
  allPages('All pages'),
  lastPage('Last page');

  const SignatureTargetMode(this.label);
  final String label;
}

/// Immutable signature asset with strokes normalized to `[0 .. 1]` of its bounds.
class SavedSignature {
  const SavedSignature({
    required this.id,
    required this.name,
    required this.strokes,
    required this.aspectRatio,
    required this.colorKey,
    required this.widthNorm,
    this.createdLabel = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final List<List<NormalizedPoint>> strokes;

  /// Visual height / width ratio preserved during placement.
  final double aspectRatio;
  final String colorKey;
  final double widthNorm;

  /// Shown only when [createdAt] is unknown.
  final String createdLabel;
  final DateTime? createdAt;

  SavedSignature copyWith({String? name, String? colorKey, double? widthNorm}) {
    return SavedSignature(
      id: id,
      name: name ?? this.name,
      strokes: strokes,
      aspectRatio: aspectRatio,
      colorKey: colorKey ?? this.colorKey,
      widthNorm: widthNorm ?? this.widthNorm,
      createdLabel: createdLabel,
      createdAt: createdAt,
    );
  }
}

/// Result of normalizing raw pad strokes to their tight bounding box.
class NormalizedSignatureResult {
  const NormalizedSignatureResult({
    required this.strokes,
    required this.aspectRatio,
  });

  final List<List<NormalizedPoint>> strokes;
  final double aspectRatio;
}

/// Normalizes [strokes] from pad coordinates `[0..1] x [0..1]` into `[0.04..0.96]`
/// of their tight bounding box while preserving visual aspect ratio.
NormalizedSignatureResult normalizeToBounds(
  List<List<NormalizedPoint>> strokes, {
  double padAspect = 1.9,
}) {
  double minX = 1.0;
  double maxX = 0.0;
  double minY = 1.0;
  double maxY = 0.0;
  int count = 0;

  for (final List<NormalizedPoint> stroke in strokes) {
    for (final NormalizedPoint p in stroke) {
      count++;
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.y > maxY) maxY = p.y;
    }
  }

  if (count == 0) {
    return const NormalizedSignatureResult(
      strokes: <List<NormalizedPoint>>[],
      aspectRatio: 0.42,
    );
  }

  final double spanX = math.max(0.05, maxX - minX);
  final double spanY = math.max(0.05, maxY - minY);
  final double visualAspect = ((spanY / padAspect) / spanX).clamp(0.22, 0.90);

  final List<List<NormalizedPoint>> normalized = <List<NormalizedPoint>>[
    for (final List<NormalizedPoint> stroke in strokes)
      <NormalizedPoint>[
        for (final NormalizedPoint p in stroke)
          NormalizedPoint(
            0.04 + ((p.x - minX) / spanX) * 0.92,
            0.06 + ((p.y - minY) / spanY) * 0.88,
          ),
      ],
  ];

  return NormalizedSignatureResult(
    strokes: normalized,
    aspectRatio: visualAspect,
  );
}

/// Validates a signature name (1..24 chars, case-insensitive unique among [existing]).
String? validateSignatureName(
  String raw,
  List<SavedSignature> existing, {
  String? excludeId,
}) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return 'Enter a signature name';
  }
  if (trimmed.length > 24) {
    return 'Name is too long (max 24 characters)';
  }
  final String lower = trimmed.toLowerCase();
  for (final SavedSignature sig in existing) {
    if (sig.id == excludeId) continue;
    if (sig.name.trim().toLowerCase() == lower) {
      return 'A signature with this name already exists';
    }
  }
  return null;
}

/// Returns the first unused default name (`"Signature 1"`, `"Signature 2"`, ...).
String nextDefaultSignatureName(List<SavedSignature> existing) {
  final Set<String> taken = <String>{
    for (final SavedSignature s in existing) s.name.trim().toLowerCase(),
  };
  int index = 1;
  while (taken.contains('signature $index')) {
    index++;
  }
  return 'Signature $index';
}

/// Resolves target 0-based page indices for signature placement.
List<int> resolveTargetPages(
  SignatureTargetMode mode,
  int currentIndex,
  int pageCount,
) {
  final int safeCount = math.max(1, pageCount);
  final int safeCurrent = currentIndex.clamp(0, safeCount - 1);
  return switch (mode) {
    SignatureTargetMode.thisPage => <int>[safeCurrent],
    SignatureTargetMode.allPages => <int>[
      for (int i = 0; i < safeCount; i++) i,
    ],
    SignatureTargetMode.lastPage => <int>[safeCount - 1],
  };
}
