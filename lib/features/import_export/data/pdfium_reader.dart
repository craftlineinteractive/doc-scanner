import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_pages.dart';

/// [PdfReader] with PDFium, the PDF part of Chrome. It works on this phone
/// only and never goes online.
class PdfiumReader implements PdfReader {
  const PdfiumReader();

  @override
  Future<PdfPages> open(String path) async {
    await pdfrxFlutterInitialize();
    try {
      final PdfDocument pdf = await PdfDocument.openFile(
        path,
        passwordProvider: () => null,
      );
      if (pdf.pages.isEmpty) {
        await pdf.dispose();
        throw const PdfIsDamaged();
      }
      return _PdfiumPages(pdf);
    } on PdfPasswordException {
      throw const PdfIsLocked();
    } on PdfException {
      throw const PdfIsDamaged();
    }
  }
}

class _PdfiumPages implements PdfPages {
  _PdfiumPages(this._pdf);

  final PdfDocument _pdf;

  @override
  int get count => _pdf.pages.length;

  @override
  Future<PdfPagePixels> draw(int index, int longSide) async {
    final PdfPage page = _pdf.pages[index];
    final double long = math.max(page.width, page.height);
    if (!(long > 0) || !long.isFinite) throw const PdfIsDamaged();
    final int w = math.max(1, (page.width / long * longSide).round());
    final int h = math.max(1, (page.height / long * longSide).round());
    final PdfImage? image;
    try {
      image = await page.render(
        width: w,
        height: h,
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble(),
        backgroundColor: 0xFFFFFFFF,
      );
    } on PdfException {
      throw const PdfIsDamaged();
    }
    if (image == null) throw const PdfIsDamaged();
    try {
      return (
        bgra: Uint8List.fromList(image.pixels),
        width: image.width,
        height: image.height,
      );
    } finally {
      image.dispose();
    }
  }

  @override
  Future<void> close() => _pdf.dispose();
}
