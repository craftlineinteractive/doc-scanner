import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/core/storage/page_file_probe.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';

List<int> _be16(int v) => <int>[v >> 8, v & 0xFF];

/// JPEG header with a large EXIF block in front of the size.
Uint8List _jpeg(int width, int height, {int exif = 60000}) =>
    Uint8List.fromList(<int>[
      0xFF, 0xD8, //
      0xFF, 0xE1, ..._be16(exif + 2), ...List<int>.filled(exif, 0xFF),
      0xFF, 0xC4, ..._be16(4), 0, 0,
      0xFF, 0xC0, ..._be16(17), 8, ..._be16(height), ..._be16(width),
      ...List<int>.filled(20, 0),
    ]);

Uint8List _png(int width, int height) {
  final ByteData d = ByteData(40)
    ..setUint32(0, 0x89504E47)
    ..setUint32(4, 0x0D0A1A0A)
    ..setUint32(16, width)
    ..setUint32(20, height);
  return d.buffer.asUint8List();
}

Uint8List _webp(String chunk, void Function(ByteData) size) {
  final Uint8List b = Uint8List(40);
  b.setAll(0, 'RIFF'.codeUnits);
  b.setAll(8, 'WEBP$chunk'.codeUnits);
  size(ByteData.sublistView(b));
  return b;
}

void main() {
  late TempDirScope temp;
  setUp(() async => temp = await TempDirScope.create(prefix: 'probe_'));
  tearDown(() => temp.dispose());

  File write(String name, List<int> bytes) =>
      temp.file(name)..writeAsBytesSync(bytes);

  test('reads the size of JPEG, PNG and WebP headers', () {
    expect(readImageSize(write('a.jpg', _jpeg(3000, 4000))), (3000, 4000));
    expect(readImageSize(write('b.png', _png(800, 600))), (800, 600));
    expect(
      readImageSize(
        write(
          'c.webp',
          _webp('VP8X', (ByteData d) {
            d.setUint16(24, 1199, Endian.little);
            d.setUint16(27, 1599, Endian.little);
          }),
        ),
      ),
      (1200, 1600),
    );
    expect(
      readImageSize(
        write(
          'd.webp',
          _webp('VP8 ', (ByteData d) {
            d.setUint16(26, 640, Endian.little);
            d.setUint16(28, 480, Endian.little);
          }),
        ),
      ),
      (640, 480),
    );
    expect(
      readImageSize(
        write(
          'e.webp',
          _webp(
            'VP8L',
            (ByteData d) => d.setUint32(21, 99 | (49 << 14), Endian.little),
          ),
        ),
      ),
      (100, 50),
    );
  });

  test('damaged files have no size and never throw', () {
    final Uint8List jpeg = _jpeg(3000, 4000);
    for (final (int i, List<int> bytes) in <List<int>>[
      <int>[],
      <int>[1, 2, 3],
      List<int>.filled(5000, 0),
      jpeg.sublist(0, 30000),
      <int>[0xFF, 0xD8, ...List<int>.filled(100, 0xFF)],
      _png(0, 0),
      _png(800, 600).sublist(0, 20),
    ].indexed) {
      expect(readImageSize(write('bad$i', bytes)), isNull, reason: 'case $i');
    }
  });

  test('sums files, lists different sizes once and counts bad pages', () async {
    final File a = write('a.jpg', _jpeg(3000, 4000));
    final File b = write('b.png', _png(800, 600));
    final File bad = write('bad.jpg', List<int>.filled(50, 7));
    final PageFilesReport report = await probePageFiles(<PageFilePaths>[
      (original: a.path, processed: null),
      (original: a.path, processed: b.path),
      (original: a.path, processed: null),
      (original: bad.path, processed: null),
      (original: temp.file('gone.jpg').path, processed: null),
    ]);
    expect(report.pageCount, 5);
    expect(report.unreadablePages, 2);
    expect(report.sizes, <(int, int)>[(3000, 4000), (800, 600)]);
    expect(report.totalBytes, a.lengthSync() * 3 + 40 + 50);
  });
}
