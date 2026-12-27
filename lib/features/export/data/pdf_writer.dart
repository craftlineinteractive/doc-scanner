import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../domain/pdf_page_layout.dart';

/// Writes a PDF with one JPEG per page straight to a file. Only the page at
/// hand is in memory, however long the document is.
class PdfWriter {
  PdfWriter._(this._file);

  static Future<PdfWriter> open(File file, {required String title}) async {
    final PdfWriter pdf = PdfWriter._(await file.open(mode: FileMode.write));
    // The second line tells other programs that the file is not text.
    await pdf._bytes(<int>[
      ...ascii.encode('%PDF-1.4\n%'), 0xE2, 0xE3, 0xCF, 0xD3, 0x0A, //
    ]);
    await pdf._object(
      3,
      '<< /Title ${pdfText(title)} /Producer (Doc Scanner) >>',
    );
    return pdf;
  }

  final RandomAccessFile _file;

  /// Where each object starts. 1 is the catalogue, 2 the page list, 3 the
  /// title.
  final Map<int, int> _starts = <int, int>{};
  final List<int> _pages = <int>[];
  int _at = 0;
  int _next = 4;

  int get pageCount => _pages.length;

  Future<void> addPage(
    Uint8List jpeg,
    PdfPageLayout Function(int w, int h) place,
  ) async {
    final (int w, int h, int channels) = _jpegSize(jpeg);
    final PdfPageLayout at = place(w, h);
    final int image = _next++, content = _next++, page = _next++;
    await _begin(image);
    await _text(
      '<< /Type /XObject /Subtype /Image /Width $w /Height $h '
      '/ColorSpace /${channels == 1 ? 'DeviceGray' : 'DeviceRGB'} '
      '/BitsPerComponent 8 /Filter /DCTDecode /Length ${jpeg.length} >>\n'
      'stream\n',
    );
    await _bytes(jpeg);
    await _text('\nendstream\nendobj\n');
    final String draw =
        'q ${_n(at.width)} 0 0 ${_n(at.height)} ${_n(at.x)} ${_n(at.y)} cm /P Do Q';
    await _object(
      content,
      '<< /Length ${draw.length} >>\nstream\n$draw\nendstream',
    );
    await _object(
      page,
      '<< /Type /Page /Parent 2 0 R '
      '/MediaBox [0 0 ${_n(at.pageWidth)} ${_n(at.pageHeight)}] '
      '/Resources << /XObject << /P $image 0 R >> >> /Contents $content 0 R >>',
    );
    _pages.add(page);
  }

  /// Writes the lists at the end and makes sure everything is on disk.
  Future<void> finish() async {
    await _object(
      2,
      '<< /Type /Pages /Count ${_pages.length} '
      '/Kids [${_pages.map((int p) => '$p 0 R').join(' ')}] >>',
    );
    await _object(1, '<< /Type /Catalog /Pages 2 0 R >>');
    final int list = _at;
    final StringBuffer out = StringBuffer(
      'xref\n0 $_next\n0000000000 65535 f \n',
    );
    for (int i = 1; i < _next; i++) {
      out.write('${_starts[i]!.toString().padLeft(10, '0')} 00000 n \n');
    }
    out.write(
      'trailer\n<< /Size $_next /Root 1 0 R /Info 3 0 R >>\n'
      'startxref\n$list\n%%EOF\n',
    );
    await _text(out.toString());
    await _file.flush();
    await _file.close();
  }

  /// Closes the file without finishing it.
  Future<void> abandon() => _file.close();

  Future<void> _begin(int id) async {
    _starts[id] = _at;
    await _text('$id 0 obj\n');
  }

  Future<void> _object(int id, String body) async {
    await _begin(id);
    await _text('$body\nendobj\n');
  }

  Future<void> _text(String text) => _bytes(ascii.encode(text));

  Future<void> _bytes(List<int> bytes) async {
    await _file.writeFrom(bytes);
    _at += bytes.length;
  }

  static String _n(double v) => v.toStringAsFixed(2);
}

/// [text] as a PDF string in any script.
String pdfText(String text) {
  final StringBuffer out = StringBuffer('<FEFF');
  for (final int unit in text.codeUnits) {
    out.write(unit.toRadixString(16).toUpperCase().padLeft(4, '0'));
  }
  return (out..write('>')).toString();
}

/// Width, height and number of colours.
(int, int, int) _jpegSize(Uint8List b) {
  int at = 2;
  while (at + 9 < b.length && b[0] == 0xFF && b[1] == 0xD8) {
    if (b[at] != 0xFF) break;
    final int kind = b[at + 1];
    if (kind == 0xFF) {
      at++;
      continue;
    }
    if (kind >= 0xC0 &&
        kind <= 0xCF &&
        kind != 0xC4 &&
        kind != 0xC8 &&
        kind != 0xCC) {
      final int h = b[at + 5] << 8 | b[at + 6], w = b[at + 7] << 8 | b[at + 8];
      if (w > 0 && h > 0) return (w, h, b[at + 9]);
      break;
    }
    at += 2 + (b[at + 2] << 8 | b[at + 3]);
  }
  throw const AppException(AppFailure.invalidData());
}
