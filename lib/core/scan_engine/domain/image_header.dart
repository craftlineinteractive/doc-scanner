/// Image types recognised by their first bytes.
enum ScanImageFormat { jpeg, png, webp, heif }

/// What an image file says about itself, read before anything is decoded.
class ImageHeader {
  const ImageHeader({
    required this.format,
    required this.width,
    required this.height,
    required this.byteLength,
    this.orientation = 1,
    this.focal,
    this.channels = 3,
    this.bitDepth = 8,
    this.isProgressive = false,
    this.coefficientBytes = 0,
    this.isComplete = true,
    this.iccProfile,
  });

  final ScanImageFormat format;

  /// Stored size, before the orientation is applied.
  final int width;
  final int height;
  final int byteLength;

  /// Wider than high once upright.
  bool get isUprightLandscape =>
      orientation >= 5 ? height > width : width > height;

  /// EXIF orientation, 1 to 8. Unknown values count as 1.
  final int orientation;

  /// Distance from lens to sensor in long sides of the photo, or `null` when
  /// the file does not tell.
  final double? focal;

  /// Colour channels as stored; 4 means transparency, or CMYK for a JPEG.
  final int channels;
  final int bitDepth;
  final bool isProgressive;

  /// Memory a progressive JPEG needs besides its bitmap.
  final int coefficientBytes;

  /// Whether the file has its proper end.
  final bool isComplete;

  /// Embedded colour profile, when there is one.
  final List<int>? iccProfile;

  bool get swapsSides => orientation >= 5;
  int get uprightWidth => swapsSides ? height : width;
  int get uprightHeight => swapsSides ? width : height;
  int get longSide => width > height ? width : height;
}
