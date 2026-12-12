import 'dart:math' as math;
import 'tool_limits.dart';

enum PageSizePreset { a4, a5, letter, legal, custom }

extension PageSizePresetMeta on PageSizePreset {
  String get label {
    switch (this) {
      case PageSizePreset.a4:
        return 'A4';
      case PageSizePreset.a5:
        return 'A5';
      case PageSizePreset.letter:
        return 'Letter';
      case PageSizePreset.legal:
        return 'Legal';
      case PageSizePreset.custom:
        return 'Custom';
    }
  }

  PureSize get mmSize {
    switch (this) {
      case PageSizePreset.a4:
        return const PureSize(210.0, 297.0);
      case PageSizePreset.a5:
        return const PureSize(148.0, 210.0);
      case PageSizePreset.letter:
        return const PureSize(215.9, 279.4);
      case PageSizePreset.legal:
        return const PureSize(215.9, 355.6);
      case PageSizePreset.custom:
        return const PureSize(210.0, 297.0);
    }
  }
}

enum PageFitMode { fit, fill, stretch }

extension PageFitModeMeta on PageFitMode {
  String get label {
    switch (this) {
      case PageFitMode.fit:
        return 'Fit';
      case PageFitMode.fill:
        return 'Fill';
      case PageFitMode.stretch:
        return 'Stretch';
    }
  }

  String get description {
    switch (this) {
      case PageFitMode.fit:
        return 'Fits entire page inside margins without cropping.';
      case PageFitMode.fill:
        return 'Fills printable area and crops excess edges.';
      case PageFitMode.stretch:
        return 'Stretches content to match the exact page shape.';
    }
  }
}

enum PdfPageMargin { none, small, large }

extension PdfPageMarginMeta on PdfPageMargin {
  String get label {
    switch (this) {
      case PdfPageMargin.none:
        return 'None';
      case PdfPageMargin.small:
        return 'Small';
      case PdfPageMargin.large:
        return 'Large';
    }
  }

  double get mm {
    switch (this) {
      case PdfPageMargin.none:
        return 0.0;
      case PdfPageMargin.small:
        return 10.0;
      case PdfPageMargin.large:
        return 20.0;
    }
  }
}

enum PdfPageOrientation { auto, portrait, landscape }

extension PdfPageOrientationMeta on PdfPageOrientation {
  String get label {
    switch (this) {
      case PdfPageOrientation.auto:
        return 'Auto';
      case PdfPageOrientation.portrait:
        return 'Portrait';
      case PdfPageOrientation.landscape:
        return 'Landscape';
    }
  }
}

class PureSize {
  const PureSize(this.width, this.height);

  final double width;
  final double height;
}

class PureRect {
  const PureRect(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
}

class CustomSizeValidation {
  const CustomSizeValidation({
    this.widthMm,
    this.heightMm,
    this.widthError,
    this.heightError,
  });

  final double? widthMm;
  final double? heightMm;
  final String? widthError;
  final String? heightError;

  bool get isValid =>
      widthError == null &&
      heightError == null &&
      widthMm != null &&
      heightMm != null;
}

final RegExp _decimalNumber = RegExp(r'^\d+(\.\d+)?$');

double? _parsePositiveDecimal(String raw) {
  final String trimmed = raw.trim();
  if (!_decimalNumber.hasMatch(trimmed)) return null;
  return double.tryParse(trimmed);
}

CustomSizeValidation validateCustomSize(String widthText, String heightText) {
  final double? w = _parsePositiveDecimal(widthText);
  final double? h = _parsePositiveDecimal(heightText);

  final String? wErr =
      (w == null ||
          w < PdfToolLimits.minCustomPageMm ||
          w > PdfToolLimits.maxCustomPageMm)
      ? 'Width must be between 50 and 1000 mm'
      : null;

  final String? hErr =
      (h == null ||
          h < PdfToolLimits.minCustomPageMm ||
          h > PdfToolLimits.maxCustomPageMm)
      ? 'Height must be between 50 and 1000 mm'
      : null;

  return CustomSizeValidation(
    widthMm: wErr == null ? w : null,
    heightMm: hErr == null ? h : null,
    widthError: wErr,
    heightError: hErr,
  );
}

PureSize resolvePageMm(
  PureSize baseMm,
  PdfPageOrientation orientation,
) {
  switch (orientation) {
    case PdfPageOrientation.auto:
    case PdfPageOrientation.portrait:
      return baseMm.width <= baseMm.height
          ? baseMm
          : PureSize(baseMm.height, baseMm.width);
    case PdfPageOrientation.landscape:
      return baseMm.width >= baseMm.height
          ? baseMm
          : PureSize(baseMm.height, baseMm.width);
  }
}

PureRect contentRect(
  PureSize pageMm,
  PdfPageMargin margin,
  PdfPageOrientation orientation,
) {
  final PureSize resolved = resolvePageMm(pageMm, orientation);
  final double m = math.min(
    margin.mm,
    math.min(resolved.width, resolved.height) * 0.35,
  );
  return PureRect(
    m,
    m,
    math.max(1.0, resolved.width - 2 * m),
    math.max(1.0, resolved.height - 2 * m),
  );
}

PureRect fitRect(
  PureRect target,
  double imageAspect,
  PageFitMode mode,
) {
  final double safeAspect = imageAspect <= 0 ? 1.0 : imageAspect;
  if (mode == PageFitMode.stretch) {
    return target;
  }
  final double targetAspect = target.width / target.height;
  double w;
  double h;
  if (mode == PageFitMode.fit) {
    if (safeAspect > targetAspect) {
      w = target.width;
      h = w / safeAspect;
    } else {
      h = target.height;
      w = h * safeAspect;
    }
  } else {
    // PageFitMode.fill
    if (safeAspect > targetAspect) {
      h = target.height;
      w = h * safeAspect;
    } else {
      w = target.width;
      h = w / safeAspect;
    }
  }
  return PureRect(
    target.left + (target.width - w) / 2,
    target.top + (target.height - h) / 2,
    w,
    h,
  );
}
