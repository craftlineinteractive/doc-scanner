import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/scan_engine_provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/platform/device_files.dart';
import '../../../core/scan_engine/domain/crop/crop_geometry.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/crop/page_proportions.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/edges/page_edges.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/utils/id_generator.dart';
import '../../scan_review/application/scan_draft_provider.dart';
import '../../scan_review/application/scan_session_provider.dart';
import '../../scan_review/domain/page_photo.dart';
import '../../scan_review/domain/scan_draft.dart';
import '../../scan_review/domain/scan_page.dart';
import '../../system_states/application/device_files_provider.dart';
import '../domain/signature_ink.dart';
import 'live_camera_provider.dart' show wholePhoto;

/// An A4 sheet at 300 dots per inch.
const int kSheetWidth = 2480, kSheetHeight = 3508;

/// A bank or identity card, 85.6 by 54 mm, at the same scale.
const int kCardLong = 1011, kCardShort = 638;

/// What the special camera modes do with a photo once it is safely stored.
class CaptureModes {
  CaptureModes(this._ref);

  final Ref _ref;

  ScanEngine get _engine => _ref.read(scanEngineProvider);
  ScanSessionNotifier get _session => _ref.read(scanSessionProvider.notifier);
  ScanDraftStore get _drafts => _ref.read(scanDraftStoreProvider)!;

  ScanPage? _page(String id) {
    for (final ScanPage p in _ref.read(scanSessionProvider).pages) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The outline that has the shape of a card. Bright cards with a coloured
  /// strip are often taken for their white part only, while the whole card is
  /// the second or third guess.
  Future<List<PagePoint>?> _cardOutline(PagePhoto photo) async {
    final EdgeFinding found = await _engine
        .findEdges(EdgeRequest(source: ImageSource.file(photo.path)))
        .result;
    final double w = found.sourceWidth.toDouble();
    final double h = found.sourceHeight.toDouble();
    final PageEdges edges = found.edges;
    for (final PageOutline o in <PageOutline>[
      PageOutline(edges.corners, edges.confidence),
      ...edges.others,
    ]) {
      if (o.confidence < 0.1) continue;
      final double ratio = pageProportions(
        <PagePoint>[for (final PagePoint p in o.corners) (x: p.x * w, y: p.y * h)],
        w,
        h,
        snap: false,
        focal: photo.focal,
      ).measured;
      final double off =
          (ratio < 1 ? 1 / ratio : ratio) / (kCardLong / kCardShort);
      if (off > 0.92 && off < 1.08) return o.corners;
    }
    return edges.isSure ? edges.corners : null;
  }

  /// Crops page [id] to the card in it, when one is found.
  Future<void> cropToCard(String id) async {
    final PagePhoto? photo = _page(id)?.photo;
    if (photo == null || photo.corners != null) return;
    try {
      final List<PagePoint>? corners = await _cardOutline(photo);
      if (corners == null) return;
      _session.updatePhoto(
        id,
        (PagePhoto p) => p.path == photo.path ? p.withCorners(corners) : p,
      );
    } on ScanException {
      // The usual search decides.
    }
  }

  /// Puts both sides of a card on one sheet, in their real size.
  ///
  /// Only when both cards are found for sure; otherwise the two photos stay
  /// pages of their own, where they can be cropped by hand, and this gives
  /// `false`.
  Future<bool> joinCard(String frontId, String backId) async {
    final DeviceFiles? device = _ref.read(deviceFilesProvider);
    final PagePhoto? front = _page(frontId)?.photo;
    final PagePhoto? back = _page(backId)?.photo;
    if (device == null || front == null || back == null) return false;
    final String id = IdGenerator().nextId();
    final List<File> cards = <File>[];
    try {
      final String path = await _drafts.newPhotoPath(id);
      final List<SheetPicture> places = <SheetPicture>[];
      for (final PagePhoto photo in <PagePhoto>[front, back]) {
        final ImageSource source = ImageSource.file(photo.path);
        final List<PagePoint>? corners = await _cardOutline(photo);
        if (corners == null) return false;
        final FlatPage card = await _engine
            .flatten(
              FlattenRequest(
                source: source,
                corners: corners,
                target: const ScanTarget(kCardLong * 2, quality: 95),
                focal: photo.focal,
              ),
            )
            .result;
        final File file = File('$path.${places.length}');
        cards.add(file);
        await file.writeAsBytes(card.jpeg);
        final bool lies = card.width >= card.height;
        final int w = lies ? kCardLong : kCardShort;
        final int h = lies ? kCardShort : kCardLong;
        places.add((
          path: file.path,
          left: (kSheetWidth - w) ~/ 2,
          top: kSheetHeight * (places.isEmpty ? 1 : 2) ~/ 3 - h ~/ 2,
          width: w,
          height: h,
        ));
      }
      await device.drawSheet(
        places,
        path,
        width: kSheetWidth,
        height: kSheetHeight,
      );
      final String kept = await _drafts.keep(id);
      final ScanPage? old = _page(backId);
      if (old == null || _page(frontId) == null) return false;
      _session.replacePages(<String>{frontId, backId}, <ScanPage>[
        ScanPage(
          id: id,
          variant: old.variant,
          filter: old.filter,
          crop: old.crop,
          photo: PagePhoto(path: kept, corners: wholePhoto, degrees: 0),
        ),
      ]);
      return true;
    } on ScanException {
      return false;
    } on DeviceFilesException {
      return false;
    } on AppException {
      return false;
    } on FileSystemException {
      return false;
    } finally {
      await _drafts.dropUnfinished(id);
      for (final File f in cards) {
        try {
          if (await f.exists()) await f.delete();
        } on FileSystemException {
          // Goes with the draft.
        }
      }
    }
  }

  /// Makes two pages of an open book, left one first. Both keep the whole
  /// photo, so the crop can be changed. Gives `false` when it stays one page.
  Future<bool> splitBook(String id) async {
    final ScanPage? page = _page(id);
    final PagePhoto? photo = page?.photo;
    if (page == null || photo == null) return false;
    final String second = IdGenerator().nextId();
    try {
      final EdgeFinding found = await _engine
          .findEdges(EdgeRequest(source: ImageSource.file(photo.path)))
          .result;
      final (List<PagePoint>, List<PagePoint>)? halves = splitSpread(
        found.edges.isSure ? found.edges.corners : wholePhoto,
        found.sourceWidth / math.max(1, found.sourceHeight),
      );
      if (halves == null) return false;
      final String path = await _drafts.newPhotoPath(second);
      await File(photo.path).copy(path);
      final String kept = await _drafts.keep(second);
      if (_page(id) == null) return false;
      _session.replacePages(<String>{id}, <ScanPage>[
        page.copyWith(photo: photo.withCorners(halves.$1)),
        page.copyWith(
          id: second,
          photo: PagePhoto(path: kept, corners: halves.$2, focal: photo.focal),
        ),
      ]);
      return true;
    } on ScanException {
      return false;
    } on AppException {
      return false;
    } on FileSystemException {
      return false;
    } finally {
      await _drafts.dropUnfinished(second);
    }
  }

  /// The ink of a signature on white paper as a PNG without its background,
  /// or `null` when no writing was found.
  Future<Uint8List?> signature(String photoPath) async {
    final ImageSource source = ImageSource.file(photoPath);
    final EdgeFinding found = await _engine
        .findEdges(EdgeRequest(source: source))
        .result;
    // The table around the paper would count as ink.
    final Uint8List jpeg = found.edges.isSure
        ? (await _engine
                  .flatten(
                    FlattenRequest(
                      source: source,
                      corners: found.edges.corners,
                      target: const ScanTarget(1600, quality: 95),
                      degrees: 0,
                    ),
                  )
                  .result)
              .jpeg
        : (await _engine
                  .load(
                    LoadRequest(
                      source: source,
                      target: const ScanTarget(1600, quality: 95),
                    ),
                  )
                  .result)
              .jpeg;
    final ui.Codec codec = await ui.instantiateImageCodec(jpeg);
    final ui.Image image = (await codec.getNextFrame()).image;
    codec.dispose();
    final int w = image.width, h = image.height;
    final Uint8List pixels = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    final SignatureInk? ink = await _cut(pixels, w, h);
    if (ink == null) return null;
    final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
      _premultiplied(ink.rgba),
    );
    final ui.ImageDescriptor raw = ui.ImageDescriptor.raw(
      buffer,
      width: ink.width,
      height: ink.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final ui.Codec inkCodec = await raw.instantiateCodec();
    final ui.Image inkImage = (await inkCodec.getNextFrame()).image;
    try {
      return (await inkImage.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
    } finally {
      inkImage.dispose();
      inkCodec.dispose();
      raw.dispose();
      buffer.dispose();
    }
  }
}

/// Outside the class, so that nothing else is sent along to the other isolate.
Future<SignatureInk?> _cut(Uint8List pixels, int w, int h) =>
    Isolate.run(() => SignatureInk.cut(pixels, w, h));

Uint8List _premultiplied(Uint8List rgba) {
  final Uint8List out = Uint8List(rgba.length);
  for (int i = 0; i < rgba.length; i += 4) {
    final int a = rgba[i + 3];
    out[i] = rgba[i] * a ~/ 255;
    out[i + 1] = rgba[i + 1] * a ~/ 255;
    out[i + 2] = rgba[i + 2] * a ~/ 255;
    out[i + 3] = a;
  }
  return out;
}

/// The two pages of an open book with corners [q] in a photo of [aspect]
/// width to height: divided in the middle of the book, not of the photo,
/// across its longer side.
(List<PagePoint>, List<PagePoint>)? splitSpread(
  List<PagePoint> q,
  double aspect,
) {
  final PlaneMap? map = PlaneMap.between(const <PagePoint>[
    (x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1), //
  ], q);
  if (map == null) return null;
  double length(PagePoint a, PagePoint b) {
    final double dx = (a.x - b.x) * aspect, dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  final double across = length(q[0], q[1]) + length(q[3], q[2]);
  final double down = length(q[0], q[3]) + length(q[1], q[2]);
  if (across >= down) {
    final PagePoint top = map.apply((x: 0.5, y: 0));
    final PagePoint bottom = map.apply((x: 0.5, y: 1));
    return (
      <PagePoint>[q[0], top, bottom, q[3]],
      <PagePoint>[top, q[1], q[2], bottom],
    );
  }
  final PagePoint left = map.apply((x: 0, y: 0.5));
  final PagePoint right = map.apply((x: 1, y: 0.5));
  return (
    <PagePoint>[q[0], q[1], right, left],
    <PagePoint>[left, right, q[2], q[3]],
  );
}

final Provider<CaptureModes> captureModesProvider = Provider<CaptureModes>(
  CaptureModes.new,
);
