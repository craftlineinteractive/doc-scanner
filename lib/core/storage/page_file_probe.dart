import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

/// Files belonging to one stored page, as absolute paths.
typedef PageFilePaths = ({String original, String? processed});

/// What the stored files of a document say about themselves.
class PageFilesReport {
  const PageFilesReport({
    required this.pageCount,
    required this.totalBytes,
    required this.unreadablePages,
    required this.sizes,
  });

  final int pageCount;
  final int totalBytes;

  /// Pages with a missing file or one that is not a known image.
  final int unreadablePages;

  /// Different pixel sizes in page order, without repeats.
  final List<(int, int)> sizes;
}

/// Reads file sizes and image headers in a background isolate.
Future<PageFilesReport> probePageFiles(List<PageFilePaths> pages) =>
    Isolate.run(() => _probe(pages));

PageFilesReport _probe(List<PageFilePaths> pages) {
  int bytes = 0;
  int unreadable = 0;
  final Set<(int, int)> sizes = <(int, int)>{};
  for (final PageFilePaths page in pages) {
    bool ok = true;
    (int, int)? shown;
    for (final String path in <String>[page.original, ?page.processed]) {
      try {
        final File file = File(path);
        bytes += file.lengthSync();
        // The processed image, when there is one, is the page people see.
        shown = readImageSize(file);
        ok = ok && shown != null;
      } on FileSystemException {
        ok = false;
      }
    }
    if (!ok) unreadable++;
    if (ok && shown != null) sizes.add(shown);
  }
  return PageFilesReport(
    pageCount: pages.length,
    totalBytes: bytes,
    unreadablePages: unreadable,
    sizes: sizes.toList(),
  );
}

/// Width and height in pixels from a JPEG, PNG or WebP header, or `null` when
/// the file is none of these or is cut off before its size.
(int, int)? readImageSize(File file) {
  final RandomAccessFile raf = file.openSync();
  try {
    final Uint8List head = raf.readSync(30);
    if (head.length < 12) return null;
    final ByteData data = ByteData.sublistView(head);
    if (head[0] == 0xFF && head[1] == 0xD8) return _jpegSize(raf);
    if (data.getUint32(0) == 0x89504E47) {
      return head.length < 24
          ? null
          : _positive(data.getUint32(16), data.getUint32(20));
    }
    final String riff = String.fromCharCodes(head, 0, 4);
    final String webp = String.fromCharCodes(head, 8, 12);
    if (riff == 'RIFF' && webp == 'WEBP' && head.length == 30) {
      return _webpSize(data, String.fromCharCodes(head, 12, 16));
    }
    return null;
  } finally {
    raf.closeSync();
  }
}

(int, int)? _positive(int width, int height) =>
    width > 0 && height > 0 ? (width, height) : null;

(int, int)? _webpSize(ByteData d, String chunk) {
  int u24(int at) => d.getUint16(at, Endian.little) | (d.getUint8(at + 2) << 16);
  switch (chunk) {
    case 'VP8X':
      return (u24(24) + 1, u24(27) + 1);
    case 'VP8L':
      final int bits = d.getUint32(21, Endian.little);
      return ((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1);
    case 'VP8 ':
      return _positive(
        d.getUint16(26, Endian.little) & 0x3FFF,
        d.getUint16(28, Endian.little) & 0x3FFF,
      );
    default:
      return null;
  }
}

(int, int)? _jpegSize(RandomAccessFile raf) {
  final int end = raf.lengthSync();
  int at = 2;
  while (at + 9 <= end) {
    raf.setPositionSync(at);
    final Uint8List seg = raf.readSync(9);
    if (seg.length < 9 || seg[0] != 0xFF) return null;
    final int marker = seg[1];
    if (marker == 0xFF) {
      at++;
      continue;
    }
    final bool isFrame =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (isFrame) {
      return _positive((seg[7] << 8) | seg[8], (seg[5] << 8) | seg[6]);
    }
    if (marker == 0xD9 || marker == 0xDA) return null;
    final int length = (seg[2] << 8) | seg[3];
    if (length < 2) return null;
    at += 2 + length;
  }
  return null;
}
