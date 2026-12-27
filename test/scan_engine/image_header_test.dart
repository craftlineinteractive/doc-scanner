import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docscanner/core/scan_engine/domain/decode_plan.dart';
import 'package:docscanner/core/scan_engine/domain/icc_to_srgb.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/image_header_reader.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/image_bytes.dart';

Matcher _throws(ScanFailure f) => throwsA(
  isA<ScanException>().having((ScanException e) => e.failure, 'failure', f),
);

void main() {
  group('header', () {
    test('reads all eight orientations, both byte orders, SHORT and LONG', () {
      for (int o = 1; o <= 8; o++) {
        for (final bool big in <bool>[true, false]) {
          for (final bool long in <bool>[true, false]) {
            final ImageHeader h = readImageHeader(
              jpeg(exif: tiff(orientation: o, big: big, long: long)),
            )!;
            expect(h.orientation, o);
            expect(h.uprightWidth, o >= 5 ? 3000 : 4000);
          }
        }
        expect(readImageHeader(png(exif: tiff(orientation: o)))!.orientation, o);
      }
    });

    test('nonsense orientation counts as upright', () {
      expect(readImageHeader(jpeg(exif: tiff(orientation: 9)))!.orientation, 1);
      expect(readExifOrientation(Uint8List(3)), 1);
      final Uint8List loop = tiff(orientation: 6)..[4] = 250;
      expect(readExifOrientation(loop), 1);
    });

    test('a cut-off file is incomplete, extra bytes after the end are fine', () {
      expect(readImageHeader(jpeg(end: false))!.isComplete, isFalse);
      expect(
        readImageHeader(jpeg(after: <int>[0, 0, 1, 2, 3]))!.isComplete,
        isTrue,
      );
      expect(readImageHeader(png(end: false))!.isComplete, isFalse);
    });

    test('knows HEIC, CMYK, progressive, transparency; rejects other files', () {
      final Uint8List heic = Uint8List.fromList(<int>[
        0, 0, 0, 24, ...'ftypheic'.codeUnits, ...List<int>.filled(12, 0), //
      ]);
      expect(
        headerProblem(readImageHeader(heic)!),
        ScanFailure.needsPlatformDecoder,
      );
      expect(
        headerProblem(readImageHeader(jpeg(components: 4))!),
        ScanFailure.unsupportedColour,
      );
      expect(readImageHeader(png(colourType: 6))!.channels, 4);
      final ImageHeader p = readImageHeader(jpeg(progressive: true))!;
      expect(p.coefficientBytes, 4000 * 3000 * 3);
      expect(readImageHeader(Uint8List.fromList('%PDF-1.7 hello'.codeUnits)), isNull);
      expect(readImageHeader(Uint8List(0)), isNull);
    });

    test('random and shortened bytes never throw', () {
      final math.Random r = math.Random(7);
      final List<Uint8List> good = <Uint8List>[
        jpeg(exif: tiff(orientation: 6), icc: <Uint8List>[Uint8List(40)]),
        png(exif: tiff(orientation: 3), icc: Uint8List(60)),
      ];
      for (int i = 0; i < 4000; i++) {
        final Uint8List b = Uint8List.fromList(good[i % 2]);
        for (int k = 0; k < 4; k++) {
          b[2 + r.nextInt(b.length - 2)] = r.nextInt(256);
        }
        readImageHeader(b);
        readImageHeader(Uint8List.sublistView(b, 0, r.nextInt(b.length)));
      }
    });
  });

  group('memory plan', () {
    ImageHeader photo(int w, int h, {bool progressive = false}) =>
        readImageHeader(jpeg(width: w, height: h, progressive: progressive))!;

    test('50 and 108 MP photos are never decoded in full', () {
      for (final FullSizeCap cap in FullSizeCap.values) {
        for (final (int, int) s in <(int, int)>[(8160, 6120), (12000, 9000)]) {
          final DecodePlan p = DecodePlan.of(photo(s.$1, s.$2), cap.longSide);
          expect(p.reduction, greaterThanOrEqualTo(2));
          expect(p.peakBytes, lessThanOrEqualTo(kScanPeakBudgetBytes));
          // 50 MP at Max gives 4080: the next size up would not fit.
          expect(
            p.outWidth,
            s.$1 == 8160 && cap == FullSizeCap.max ? 4080 : cap.longSide,
          );
        }
      }
    });

    test('small images are not enlarged', () {
      final DecodePlan p = DecodePlan.of(photo(800, 600), 5000);
      expect((p.outWidth, p.outHeight, p.reduction), (800, 600, 1));
    });

    test('images beyond the budget are refused', () {
      expect(() => DecodePlan.of(photo(40000, 100), 512), _throws(ScanFailure.tooLarge));
      expect(
        () => DecodePlan.of(photo(12000, 9000, progressive: true), 512),
        _throws(ScanFailure.tooLarge),
      );
      expect(
        () => DecodePlan.of(readImageHeader(png(width: 12000, height: 9000))!, 512),
        _throws(ScanFailure.tooLarge),
      );
      expect(() => DecodePlan.of(photo(0, 100), 512), _throws(ScanFailure.empty));
      expect(
        () => DecodePlan.of(readImageHeader(jpeg(end: false))!, 512),
        _throws(ScanFailure.damaged),
      );
    });
  });

  group('colour profile', () {
    test('joins parts in order and turns Display P3 into sRGB', () {
      final Uint8List icc = iccProfile(kP3Primaries);
      final ImageHeader h = readImageHeader(
        jpeg(
          icc: <Uint8List>[
            Uint8List.sublistView(icc, 0, 100),
            Uint8List.sublistView(icc, 100),
          ],
        ),
      )!;
      expect(h.iccProfile, icc);
      final IccToSrgb c = IccToSrgb.parse(icc)!;
      // Values from LittleCMS 2.16 for this same profile.
      const Map<(int, int, int), (int, int, int)> known =
          <(int, int, int), (int, int, int)>{
            (200, 60, 60): (219, 37, 49),
            (60, 190, 80): (0, 195, 59),
            (70, 80, 200): (66, 79, 209),
            (180, 180, 180): (181, 181, 181),
          };
      known.forEach(((int, int, int) from, (int, int, int) to) {
        expect(c.convert(from.$1, from.$2, from.$3), to);
      });
      final (int, int, int) grey = c.convert(128, 128, 128);
      for (final int v in <int>[grey.$1, grey.$2, grey.$3]) {
        expect(v, inInclusiveRange(126, 130), reason: 'grey stays grey');
      }
      final (int, int, int) red = c.convert(200, 60, 60);
      expect(red.$1, greaterThan(210), reason: 'P3 red is stronger than sRGB red');
      expect(red.$2, lessThan(55));
    });

    test('leaves sRGB, unknown and damaged profiles alone', () {
      expect(IccToSrgb.parse(iccProfile(kSrgbPrimaries, gamma: 2.2)), isNotNull);
      expect(IccToSrgb.parse(Uint8List(10)), isNull);
      expect(IccToSrgb.parse(Uint8List(400)), isNull);
      final Uint8List cut = iccProfile(kP3Primaries);
      expect(IccToSrgb.parse(Uint8List.sublistView(cut, 0, 210)), isNull);
    });
  });

  test('the lens distance comes from the photo part of EXIF', () {
    // 27 mm on a 4:3 photo: 27 * 5 / 4 / 43.27 long sides.
    final ImageHeader h = readImageHeader(
      jpeg(exif: tiffWithFocal(27, orientation: 6)),
    )!;
    expect(h.orientation, 6);
    expect(h.focal, closeTo(0.78, 0.001));
    expect(readImageHeader(jpeg(exif: tiff(orientation: 1)))!.focal, isNull);
    expect(readImageHeader(jpeg(exif: tiffWithFocal(0)))!.focal, isNull);
    // The list for the photo lies outside a block that was cut off.
    final Uint8List cut = tiffWithFocal(27).sublist(0, 36);
    expect(readImageHeader(jpeg(exif: cut))!.focal, isNull);
  });
}
