import '../../annotation/domain/annotation_palette.dart';

/// Watermark text angle presets in degrees.
enum WatermarkRotation {
  horizontal('Horizontal', 0),
  diagonalUp('Diagonal up', -45),
  diagonalDown('Diagonal down', 45);

  const WatermarkRotation(this.label, this.degrees);
  final String label;
  final double degrees;
}

/// Which pages of a document receive the applied watermark.
enum WatermarkScope {
  allPages('All pages'),
  currentPage('Current page');

  const WatermarkScope(this.label);
  final String label;
}

/// Immutable watermark configuration applied to a document.
class WatermarkSpec {
  const WatermarkSpec({
    this.enabled = true,
    this.text = 'CONFIDENTIAL',
    this.opacity = 0.30,
    this.sizeNorm = 0.10,
    this.rotation = WatermarkRotation.diagonalUp,
    this.positionIndex = 4,
    this.tiled = false,
    this.colorKey = AnnotationPalette.greyKey,
    this.scope = WatermarkScope.allPages,
    this.targetPageIndex,
  });

  final bool enabled;
  final String text;
  final double opacity;

  /// Font height relative to page width (`0.04 .. 0.20`).
  final double sizeNorm;
  final WatermarkRotation rotation;

  /// 3x3 anchor grid index (`0..8`, default `4` center).
  final int positionIndex;
  final bool tiled;
  final String colorKey;
  final WatermarkScope scope;
  final int? targetPageIndex;

  bool appliesToPage(int pageIndex) {
    if (!enabled) return false;
    if (scope == WatermarkScope.allPages) return true;
    return targetPageIndex == pageIndex;
  }

  WatermarkSpec copyWith({
    bool? enabled,
    String? text,
    double? opacity,
    double? sizeNorm,
    WatermarkRotation? rotation,
    int? positionIndex,
    bool? tiled,
    String? colorKey,
    WatermarkScope? scope,
    int? targetPageIndex,
  }) {
    return WatermarkSpec(
      enabled: enabled ?? this.enabled,
      text: text ?? this.text,
      opacity: opacity ?? this.opacity,
      sizeNorm: sizeNorm ?? this.sizeNorm,
      rotation: rotation ?? this.rotation,
      positionIndex: positionIndex ?? this.positionIndex,
      tiled: tiled ?? this.tiled,
      colorKey: colorKey ?? this.colorKey,
      scope: scope ?? this.scope,
      targetPageIndex: targetPageIndex ?? this.targetPageIndex,
    );
  }
}

/// Validates watermark text: trimmed 1..40 chars and no ASCII control chars.
String? validateWatermarkText(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return 'Enter watermark text';
  }
  if (trimmed.length > 40) {
    return 'Watermark is too long (max 40 characters)';
  }
  for (final int unit in trimmed.codeUnits) {
    if (unit < 32 || unit == 127) {
      return 'Watermark cannot contain control characters';
    }
  }
  return null;
}
