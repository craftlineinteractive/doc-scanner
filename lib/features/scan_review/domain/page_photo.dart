import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';

/// The real photo behind a scanned page and how it is cropped.
///
/// The photo itself is never changed; the flat page is always made again from
/// it with these settings.
class PagePhoto {
  const PagePhoto({
    required this.path,
    this.corners,
    this.degrees,
    this.focal,
    this.flat,
  });

  /// Absolute path of the untouched original. Never logged.
  final String path;

  /// Chosen corners as fractions of the upright photo, or `null` to use the
  /// ones that are found.
  final List<PagePoint>? corners;

  /// Small turn of the content; `null` lets the engine decide. Once decided it
  /// is kept, so the saved page is turned exactly like the one on screen.
  final double? degrees;

  /// Distance from lens to sensor in long sides of the photo, when the camera
  /// told it. Helps to work out the page's shape.
  final double? focal;

  /// The flat page in screen size and without a filter, or `null` when a
  /// setting changed since. The full size is only made for saving.
  final FlatPage? flat;

  /// Other corners, so the old flat page and its angle no longer count.
  PagePhoto withCorners(List<PagePoint> corners) =>
      PagePhoto(path: path, corners: corners, focal: focal);

  /// What the engine found by itself.
  PagePhoto withFound(List<PagePoint> corners, double degrees) =>
      PagePhoto(path: path, corners: corners, degrees: degrees, focal: focal);

  PagePhoto withFlat(FlatPage flat) => PagePhoto(
    path: path,
    corners: corners,
    degrees: flat.degrees,
    focal: focal,
    flat: flat,
  );

  /// The flat page has to be made again, with the same corners and angle.
  PagePhoto withoutFlat() =>
      PagePhoto(path: path, corners: corners, degrees: degrees, focal: focal);
}
