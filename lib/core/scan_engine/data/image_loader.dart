import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dartcv4/dartcv.dart' as cv;

import '../domain/crop/border_cleaner.dart';
import '../domain/crop/corner_editor.dart';
import '../domain/crop/crop_geometry.dart';
import '../domain/crop/flatten_request.dart';
import '../domain/crop/page_proportions.dart';
import '../domain/crop/tilt_finder.dart';
import '../domain/decode_plan.dart';
import '../domain/edges/geometry.dart';
import '../domain/edges/page_edge_finder.dart';
import '../domain/edges/page_edges.dart';
import '../domain/icc_to_srgb.dart';
import '../domain/image_header.dart';
import '../domain/image_header_reader.dart';
import '../domain/look/look_painter.dart';
import '../domain/look/page_look.dart';
import '../domain/look/paper_map.dart';
import '../domain/scan_failure.dart';
import '../domain/scan_request.dart';
import 'native_scope.dart';

part 'page_flattener.dart';

/// Called between stages; throws when the work was cancelled.
typedef Checkpoint = Future<void> Function();

/// Throws `engineUnavailable` when the native library is not there.
///
/// Dart looks a native function up on its first call and throws an
/// [ArgumentError] when that fails, so one harmless call is enough.
void requireNativeLibrary() {
  try {
    cv.openCvVersion();
  } on ArgumentError {
    throw const ScanException(ScanFailure.engineUnavailable);
  }
}

/// Reads the bytes of [source], refusing oversized files before opening them.
Uint8List readSource(ImageSource source) {
  final Uint8List bytes;
  switch (source) {
    case BytesImageSource(bytes: final Uint8List b):
      bytes = b;
    case PixelsImageSource():
      // A bare frame has no file to read.
      throw const ScanException(ScanFailure.unsupportedFormat);
    case FileImageSource(:final String path):
      try {
        final File file = File(path);
        if (file.lengthSync() > kScanMaxFileBytes) {
          throw const ScanException(ScanFailure.tooLarge);
        }
        bytes = file.readAsBytesSync();
      } on FileSystemException {
        throw const ScanException(ScanFailure.unreadable);
      }
  }
  if (bytes.isEmpty) throw const ScanException(ScanFailure.empty);
  if (bytes.length > kScanMaxFileBytes) {
    throw const ScanException(ScanFailure.tooLarge);
  }
  return bytes;
}

/// Header of [bytes], or a typed failure.
ImageHeader requireHeader(Uint8List bytes) {
  final ImageHeader? header = readImageHeader(bytes);
  if (header == null) {
    final bool looksKnown =
        bytes.length > 3 &&
        ((bytes[0] == 0xFF && bytes[1] == 0xD8) ||
            (bytes[0] == 0x89 && bytes[1] == 0x50));
    throw ScanException(
      looksKnown ? ScanFailure.damaged : ScanFailure.unsupportedFormat,
    );
  }
  return header;
}

/// Decodes [source] upright, in sRGB, on white, no longer than the target.
///
/// The JPEG that comes out has no EXIF, no location and no colour profile.
Future<EngineImage> loadImage(
  ImageSource source,
  ScanTarget target,
  Checkpoint checkpoint, {
  PageLook look = PageLook.original,
}) async {
  final _Laps laps = _Laps();
  final NativeScope scope = NativeScope();
  try {
    final (cv.Mat image, ImageHeader header) = await _open(
      source,
      target.longSide,
      checkpoint,
      laps,
      scope,
    );
    await _applyLook(image, look, checkpoint, scope);
    laps.add('look');
    final Uint8List jpeg = encodeJpeg(image, target.quality);
    laps.add('encode');
    return EngineImage(
      jpeg: jpeg,
      width: image.cols,
      height: image.rows,
      sourceFormat: header.format,
      sourceWidth: header.uprightWidth,
      sourceHeight: header.uprightHeight,
      timings: laps.all,
    );
  } on cv.CvException {
    throw const ScanException(ScanFailure.damaged);
  } finally {
    scope.close();
  }
}

/// Finds the page in [source]: searches a small copy and measures the corners
/// on a larger one.
Future<EdgeFinding> findEdges(
  ImageSource source,
  EdgeEffort effort,
  Checkpoint checkpoint, {
  bool refine = true,
  bool withDetail = false,
}) async {
  final _Laps laps = _Laps();
  final RgbImage small;
  final RgbImage? large;
  final int fullWidth, fullHeight;
  if (source is PixelsImageSource) {
    if (source.width < 32 ||
        source.height < 32 ||
        source.rgb.length != source.width * source.height * 3) {
      throw const ScanException(ScanFailure.internal);
    }
    small = RgbImage(source.rgb, source.width, source.height);
    large = null;
    (fullWidth, fullHeight) = (source.width, source.height);
  } else {
    final NativeScope scope = NativeScope();
    try {
      final (cv.Mat image, ImageHeader h) = await _open(
        source,
        refine ? kEdgeRefineSide : ScanTarget.detection.longSide,
        checkpoint,
        laps,
        scope,
      );
      (fullWidth, fullHeight) = (h.uprightWidth, h.uprightHeight);
      large = refine ? _pixels(image) : null;
      final double scale =
          ScanTarget.detection.longSide / math.max(image.cols, image.rows);
      small = scale >= 1
          ? _pixels(image)
          : _pixels(
              scope.keep(
                cv.resize(image, (
                  math.max(1, (image.cols * scale).round()),
                  math.max(1, (image.rows * scale).round()),
                ), interpolation: cv.INTER_AREA),
              ),
            );
    } on cv.CvException {
      throw const ScanException(ScanFailure.damaged);
    } finally {
      // The search is plain Dart, so nothing native is held during it.
      scope.close();
    }
  }
  laps.add('copies');

  final PageSearch search = PageSearch(small, effort: effort);
  for (final (String name, void Function() run) in search.steps) {
    await checkpoint();
    run();
    laps.add(name);
  }
  await checkpoint();
  final PageEdges edges = search.finish(large: large);
  laps.add('refine');
  return EdgeFinding(
    edges: edges,
    sourceWidth: fullWidth,
    sourceHeight: fullHeight,
    timings: laps.all,
    detail: withDetail ? EdgeDetail.of(search) : null,
  );
}

/// Longest side of the copy on which corners are measured.
const int kEdgeRefineSide = 1600;

/// Times the stages of one piece of work.
class _Laps {
  final Stopwatch _watch = Stopwatch()..start();
  final List<StageTiming> all = <StageTiming>[];

  void add(String stage) {
    all.add(StageTiming(stage, _watch.elapsedMicroseconds));
    _watch.reset();
  }
}

/// Opens [source] as blue, green, red pixels: upright, in sRGB, on white and
/// no longer than [longSide]. With [asDecoded] the size the decoder gives is
/// kept, a little larger than asked, so that pixels are not resampled here.
Future<(cv.Mat, ImageHeader)> _open(
  ImageSource source,
  int longSide,
  Checkpoint checkpoint,
  _Laps laps,
  NativeScope scope, {
  bool asDecoded = false,
}) async {
  final Uint8List bytes = readSource(source);
  final ImageHeader header = requireHeader(bytes);
  final DecodePlan plan = DecodePlan.of(header, longSide);
  laps.add('read');
  requireNativeLibrary();
  await checkpoint();

  cv.Mat image = _decode(bytes, header, plan, scope);
  laps.add('decode');
  await checkpoint();

  image = _to8BitOnWhite(image, scope);
  if (!asDecoded &&
      (image.cols != plan.outWidth || image.rows != plan.outHeight)) {
    image = _replace(
      scope,
      image,
      cv.resize(image, (
        plan.outWidth,
        plan.outHeight,
      ), interpolation: cv.INTER_AREA),
    );
  }
  if (image.channels != 3) {
    image = _replace(
      scope,
      image,
      cv.cvtColor(
        image,
        image.channels == 4 ? cv.COLOR_BGRA2BGR : cv.COLOR_GRAY2BGR,
      ),
    );
  }
  laps.add('resize');
  await checkpoint();

  _toSrgb(image, header);
  image = _upright(image, header.orientation, scope);
  laps.add('colour and turn');
  await checkpoint();
  return (image, header);
}

/// A copy of the pixels as red, green, blue, outside native memory.
RgbImage _pixels(cv.Mat image) {
  final Uint8List p = Uint8List.fromList(image.data);
  for (int i = 0; i + 2 < p.length; i += 3) {
    final int blue = p[i];
    p[i] = p[i + 2];
    p[i + 2] = blue;
  }
  return RgbImage(p, image.cols, image.rows);
}

/// JPEG of raw red, green, blue pixels.
Uint8List pixelsToJpeg(Uint8List rgb, int width, int height, int quality) {
  if (rgb.length != width * height * 3) {
    throw const ScanException(ScanFailure.internal);
  }
  final NativeScope scope = NativeScope();
  try {
    final cv.Mat image = scope.keep(
      cv.Mat.zeros(height, width, cv.MatType.CV_8UC3),
    );
    final Uint8List p = image.data;
    for (int i = 0; i < rgb.length; i += 3) {
      p[i] = rgb[i + 2];
      p[i + 1] = rgb[i + 1];
      p[i + 2] = rgb[i];
    }
    return encodeJpeg(image, quality);
  } finally {
    scope.close();
  }
}

/// JPEG bytes of [image], without metadata.
Uint8List encodeJpeg(cv.Mat image, int quality) {
  final cv.VecI32 params = cv.VecI32.fromList(<int>[
    cv.IMWRITE_JPEG_QUALITY,
    quality,
  ]);
  try {
    final (bool ok, Uint8List bytes) = cv.imencode(
      '.jpg',
      image,
      params: params,
    );
    if (!ok) throw const ScanException(ScanFailure.internal);
    return bytes;
  } finally {
    params.dispose();
  }
}

cv.Mat _replace(NativeScope scope, cv.Mat old, cv.Mat next) {
  scope.keep(next);
  scope.free(old);
  return next;
}

cv.Mat _decode(
  Uint8List bytes,
  ImageHeader header,
  DecodePlan plan,
  NativeScope scope,
) {
  // The orientation is applied once, by [_upright], never by the decoder.
  final int flags =
      cv.IMREAD_IGNORE_ORIENTATION |
      (header.format == ScanImageFormat.jpeg
          ? switch (plan.reduction) {
              8 => cv.IMREAD_REDUCED_COLOR_8,
              4 => cv.IMREAD_REDUCED_COLOR_4,
              2 => cv.IMREAD_REDUCED_COLOR_2,
              _ => cv.IMREAD_COLOR,
            }
          : cv.IMREAD_ANYCOLOR | cv.IMREAD_ANYDEPTH);
  final cv.VecUChar buffer = cv.VecUChar.fromList(bytes);
  try {
    final cv.Mat image = scope.keep(
      cv.imdecodeVec(
        buffer,
        header.format == ScanImageFormat.jpeg ? flags : cv.IMREAD_UNCHANGED,
      ),
    );
    if (image.isEmpty) throw const ScanException(ScanFailure.damaged);
    return image;
  } finally {
    buffer.dispose();
  }
}

/// Brings 16-bit images to 8 bits and puts transparent ones on white.
cv.Mat _to8BitOnWhite(cv.Mat source, NativeScope scope) {
  cv.Mat image = source;
  if (image.type.depth == cv.MatType.CV_16U) {
    image = _replace(
      scope,
      image,
      image.convertTo(
        cv.MatType.makeType(cv.MatType.CV_8U, image.channels),
        alpha: 1 / 257,
      ),
    );
  }
  if (image.channels == 4) {
    final Uint8List p = image.data;
    for (int i = 0; i < p.length; i += 4) {
      final int a = p[i + 3];
      if (a == 255) continue;
      final int white = 255 * (255 - a);
      p[i] = (p[i] * a + white + 127) ~/ 255;
      p[i + 1] = (p[i + 1] * a + white + 127) ~/ 255;
      p[i + 2] = (p[i + 2] * a + white + 127) ~/ 255;
      p[i + 3] = 255;
    }
  }
  return image;
}

/// Rewrites the pixels in place when the file has a wide-colour profile.
void _toSrgb(cv.Mat image, ImageHeader header) {
  final List<int>? stored = header.iccProfile;
  if (stored == null) return;
  Uint8List icc = Uint8List.fromList(stored);
  if (header.format == ScanImageFormat.png) {
    try {
      icc = Uint8List.fromList(zlib.decode(icc));
    } on FormatException {
      return;
    }
  }
  final IccToSrgb? profile = IccToSrgb.parse(icc);
  if (profile == null) return;
  const int steps = 4095;
  final Uint8List encode = Uint8List.fromList(<int>[
    for (int i = 0; i <= steps; i++) IccToSrgb.encodeSrgb(i / steps),
  ]);
  int out(double v) =>
      encode[v <= 0 ? 0 : (v >= 1 ? steps : (v * steps + 0.5).toInt())];
  final Float64List r = profile.toLinear[0];
  final Float64List g = profile.toLinear[1];
  final Float64List b = profile.toLinear[2];
  final Float64List m = profile.matrix;
  final Uint8List p = image.data;
  for (int i = 0; i + 2 < p.length; i += 3) {
    final double lb = b[p[i]], lg = g[p[i + 1]], lr = r[p[i + 2]];
    p[i] = out(m[6] * lr + m[7] * lg + m[8] * lb);
    p[i + 1] = out(m[3] * lr + m[4] * lg + m[5] * lb);
    p[i + 2] = out(m[0] * lr + m[1] * lg + m[2] * lb);
  }
}

/// Applies EXIF orientation 1 to 8.
cv.Mat _upright(cv.Mat image, int orientation, NativeScope scope) {
  cv.Mat turned(cv.Mat m) => switch (orientation) {
    2 => cv.flip(m, 1),
    3 => cv.rotate(m, cv.ROTATE_180),
    4 => cv.flip(m, 0),
    5 || 6 => cv.rotate(m, cv.ROTATE_90_CLOCKWISE),
    _ => cv.rotate(m, cv.ROTATE_90_COUNTERCLOCKWISE),
  };
  if (orientation == 1) return image;
  final cv.Mat result = _replace(scope, image, turned(image));
  // 5 and 7 are mirrored as well as turned.
  if (orientation == 5 || orientation == 7) cv.flip(result, 1, dst: result);
  return result;
}
