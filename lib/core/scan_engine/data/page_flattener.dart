part of 'image_loader.dart';

/// Longest side of the grey copy on which the tilt of the print is measured.
const int _tiltSide = 900;

/// Cuts out the page of [request] and makes it flat.
///
/// The pixels are resampled once, from the decoded photo straight to the
/// result. A photo much larger than needed is decoded smaller first.
Future<FlatPage> flattenPage(
  FlattenRequest request,
  Checkpoint checkpoint,
) async {
  final _Laps laps = _Laps();
  final NativeScope scope = NativeScope();
  try {
    final Uint8List bytes = readSource(request.source);
    final ImageHeader header = requireHeader(bytes);
    final double w = header.uprightWidth.toDouble();
    final double h = header.uprightHeight.toDouble();
    if (!CornerEditor.isAllowed(
      <PagePoint>[
        // Found corners may lie a little outside the photo.
        for (final PagePoint p in request.corners)
          (x: p.x.clamp(0.0, 1.0), y: p.y.clamp(0.0, 1.0)),
      ],
      w,
      h,
    )) {
      throw const ScanException(ScanFailure.internal);
    }
    final List<PagePoint> corners = <PagePoint>[
      for (final PagePoint p in request.corners) (x: p.x * w, y: p.y * h),
    ];
    final PageProportions shape = _shapeOf(
      request.shape,
      corners,
      w,
      h,
      request.focal ?? header.focal,
    );
    FlatSize size = FlatSize.of(corners, shape.ratio, request.target.longSide);

    // Half, a quarter or an eighth, as long as it is not smaller than needed.
    final cv.Mat image = (await _open(
      BytesImageSource(bytes),
      (header.longSide / size.shrink).ceil(),
      checkpoint,
      laps,
      scope,
      asDecoded: true,
    )).$1;
    final double scale = math.max(image.cols, image.rows) / math.max(w, h);
    final List<PagePoint> from = <PagePoint>[
      for (final PagePoint p in trimmedCorners(corners, w, h))
        (x: p.x * scale, y: p.y * scale),
    ];
    if (scale < 1) {
      // Memory may have forced a smaller copy; do not enlarge it again.
      size = FlatSize.of(from, shape.ratio, size.longSide);
    }

    double degrees = request.degrees ?? 0;
    double sure = 0;
    if (request.degrees == null) {
      final PrintTilt tilt = _measureTilt(image, from, size, scope);
      sure = tilt.confidence;
      if (tilt.isWorthFixing) degrees = -tilt.degrees;
    }
    laps.add('tilt');
    await checkpoint();

    final cv.Mat smooth = _softened(image, size.shrink, scope);
    laps.add('smooth');
    await checkpoint();
    cv.Mat flat = _warp(
      smooth,
      from,
      size.width,
      size.height,
      degrees,
      cv.INTER_CUBIC,
      scope, //
    );
    scope.free(smooth);
    laps.add('flatten');
    await checkpoint();

    if (request.isFlipped) flat = _replace(scope, flat, cv.flip(flat, 1));
    flat = switch (request.quarterTurns % 4) {
      1 => _replace(scope, flat, cv.rotate(flat, cv.ROTATE_90_CLOCKWISE)),
      2 => _replace(scope, flat, cv.rotate(flat, cv.ROTATE_180)),
      3 => _replace(
        scope,
        flat,
        cv.rotate(flat, cv.ROTATE_90_COUNTERCLOCKWISE),
      ),
      _ => flat,
    };
    // A whole photo has no page border to clean.
    if (!_isWhole(corners, w, h)) cleanBorder(flat.data, flat.cols, flat.rows);
    await _applyLook(flat, request.look, checkpoint, scope);
    laps.add('look');
    final Uint8List jpeg = encodeJpeg(flat, request.target.quality);
    laps.add('encode');
    return FlatPage(
      jpeg: jpeg,
      width: flat.cols,
      height: flat.rows,
      proportions: shape,
      degrees: degrees,
      tiltConfidence: sure,
      timings: laps.all,
    );
  } on cv.CvException {
    throw const ScanException(ScanFailure.damaged);
  } finally {
    scope.close();
  }
}

PageProportions _shapeOf(
  PageShape shape,
  List<PagePoint> corners,
  double width,
  double height,
  double? focal,
) {
  // The whole photo is not a page of a standard size.
  final PageProportions found = _isWhole(corners, width, height)
      ? PageProportions(width / height, measured: width / height)
      : pageProportions(corners, width, height, focal: focal);
  return switch (shape) {
    AutomaticShape() => found,
    FixedShape(:final double ratio) => PageProportions(
      found.isWide == ratio > 1 ? ratio : 1 / ratio,
      measured: found.measured,
    ),
  };
}

/// The corners are those of the photo itself.
bool _isWhole(List<PagePoint> corners, double width, double height) =>
    List<bool>.generate(4, (int i) {
      final double x = i == 1 || i == 2 ? width : 0, y = i > 1 ? height : 0;
      return (corners[i].x - x).abs() < width * 0.005 &&
          (corners[i].y - y).abs() < height * 0.005;
    }).every((bool near) => near);

/// Fine print would flicker when pixels are skipped, so it is softened by as
/// much as the page shrinks.
cv.Mat _softened(cv.Mat image, double shrink, NativeScope scope) {
  if (shrink < 1.1) return image;
  final double sigma = 0.5 * math.sqrt(shrink * shrink - 1);
  return _replace(scope, image, cv.gaussianBlur(image, (0, 0), sigma));
}

PrintTilt _measureTilt(
  cv.Mat image,
  List<PagePoint> from,
  FlatSize size,
  NativeScope scope,
) {
  final double scale = math.min(1, _tiltSide / size.longSide);
  final int w = math.max(1, (size.width * scale).round());
  final int h = math.max(1, (size.height * scale).round());
  // Twice as large and averaged, so that thin print survives.
  final cv.Mat twice = _warp(
    image,
    from,
    w * 2,
    h * 2,
    0,
    cv.INTER_LINEAR,
    scope,
  );
  final cv.Mat small = _replace(
    scope,
    twice,
    cv.resize(twice, (w, h), interpolation: cv.INTER_AREA),
  );
  final cv.Mat grey = _replace(
    scope,
    small,
    cv.cvtColor(small, cv.COLOR_BGR2GRAY),
  );
  final Uint8List pixels = Uint8List.fromList(grey.data);
  scope.free(grey);
  return findTilt(pixels, w, h);
}

/// The page with corners [from] as a flat picture, content turned clockwise by
/// [degrees].
cv.Mat _warp(
  cv.Mat image,
  List<PagePoint> from,
  int width,
  int height,
  double degrees,
  int smoothing,
  NativeScope scope,
) {
  final PlaneMap? map = PlaneMap.between(<PagePoint>[
    (x: 0, y: 0), (x: width.toDouble(), y: 0), //
    (x: width.toDouble(), y: height.toDouble()), (x: 0, y: height.toDouble()),
  ], from);
  if (map == null) throw const ScanException(ScanFailure.internal);
  final List<PagePoint> frame = turnedFrame(width, height, degrees);
  // Corners count from the rim of a pixel, the library from its middle.
  final PlaneMap? middle = PlaneMap.between(
    <PagePoint>[
      (x: -0.5, y: -0.5), (x: width - 0.5, y: -0.5), //
      (x: width - 0.5, y: height - 0.5), (x: -0.5, y: height - 0.5),
    ],
    <PagePoint>[
      for (final PagePoint p in frame.map(map.apply))
        (x: p.x - 0.5, y: p.y - 0.5),
    ],
  );
  if (middle == null) throw const ScanException(ScanFailure.internal);
  final cv.Mat numbers = scope.keep(
    cv.Mat.fromList(3, 3, cv.MatType.CV_64FC1, middle.m),
  );
  final cv.Mat out = scope.keep(
    cv.warpPerspective(
      image,
      numbers,
      (width, height),
      flags: smoothing | cv.WARP_INVERSE_MAP,
      borderMode: cv.BORDER_REPLICATE,
    ),
  );
  scope.free(numbers);
  return out;
}

/// Changes [flat] itself to [look]. The paper is worked out from a small copy,
/// so a preview and the full page are treated alike.
Future<void> _applyLook(
  cv.Mat flat,
  PageLook look,
  Checkpoint checkpoint,
  NativeScope scope,
) async {
  if (look.changesNothing) return;
  final double scale = math.min(
    1,
    kPaperMapSide / math.max(flat.cols, flat.rows),
  );
  final cv.Mat small = scope.keep(
    cv.resize(flat, (
      math.max(1, (flat.cols * scale).round()),
      math.max(1, (flat.rows * scale).round()),
    ), interpolation: cv.INTER_AREA),
  );
  final RgbImage copy = _pixels(small);
  scope.free(small);
  final PaperMap map = PaperMap.of(
    copy.rgb,
    copy.width,
    copy.height,
    keepsTint: look.filter == PageFilter.vivid,
  );
  await checkpoint();
  // A view of the native pixels, so no second full-size copy is needed.
  final LookPainter painter = LookPainter(
    flat.data,
    flat.cols,
    flat.rows,
    map,
    look,
    blueFirst: true,
  );
  for (int y = 0; y < flat.rows; y++) {
    painter.row(y);
    if (y % 256 == 255) await checkpoint();
  }
}
