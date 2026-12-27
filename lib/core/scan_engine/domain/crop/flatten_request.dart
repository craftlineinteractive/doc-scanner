import 'dart:typed_data';

import '../edges/geometry.dart';
import '../look/page_look.dart';
import '../scan_request.dart';
import 'page_proportions.dart';

/// Shape of the flat page.
sealed class PageShape {
  const PageShape();

  /// Worked out from the corners, set to a standard size when close enough.
  static const PageShape automatic = AutomaticShape();

  /// Width over height chosen by the user, for an upright page. A page lying
  /// on its side gets the same shape on its side.
  const factory PageShape.fixed(double ratio) = FixedShape;
}

final class AutomaticShape extends PageShape {
  const AutomaticShape();
}

final class FixedShape extends PageShape {
  const FixedShape(this.ratio);
  final double ratio;
}

/// Cuts the page out of a photo and makes it flat. The photo is only read.
class FlattenRequest {
  const FlattenRequest({
    required this.source,
    required this.corners,
    required this.target,
    this.shape = PageShape.automatic,
    this.degrees,
    this.focal,
    this.quarterTurns = 0,
    this.isFlipped = false,
    this.look = PageLook.original,
    this.priority = ScanPriority.normal,
    this.replaceKey,
    this.timeout = const Duration(seconds: 30),
  });

  final ImageSource source;

  /// Top left, top right, bottom right, bottom left, as fractions of the
  /// upright photo.
  final List<PagePoint> corners;
  final ScanTarget target;
  final PageShape shape;

  /// Turns the content clockwise by this angle. `null` straightens the print
  /// when it is clearly crooked, 0 leaves it alone.
  final double? degrees;

  /// Distance from lens to sensor in long sides of the photo, when the camera
  /// told it. Otherwise the file is asked.
  final double? focal;

  /// Clockwise quarter turns after flattening.
  final int quarterTurns;

  /// Mirrored left to right, before the quarter turns.
  final bool isFlipped;

  /// Filter for the finished page.
  final PageLook look;
  final ScanPriority priority;

  /// A newer request with the same key cancels the older one.
  final String? replaceKey;
  final Duration timeout;
}

/// A flat page and how it was made.
class FlatPage {
  const FlatPage({
    required this.jpeg,
    required this.width,
    required this.height,
    required this.proportions,
    required this.degrees,
    required this.tiltConfidence,
    required this.timings,
  });

  final Uint8List jpeg;
  final int width;
  final int height;

  /// Before the quarter turns.
  final PageProportions proportions;

  /// The turn that was applied; store it to get the same page again.
  final double degrees;
  final double tiltConfidence;
  final List<StageTiming> timings;

  FlatPage withJpeg(Uint8List bytes) => FlatPage(
    jpeg: bytes,
    width: width,
    height: height,
    proportions: proportions,
    degrees: degrees,
    tiltConfidence: tiltConfidence,
    timings: timings,
  );
}
