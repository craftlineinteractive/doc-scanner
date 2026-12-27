import 'dart:typed_data';

/// A PDF cannot be opened without its password.
class PdfIsLocked implements Exception {
  const PdfIsLocked();
}

/// The file is not a PDF that can be read.
class PdfIsDamaged implements Exception {
  const PdfIsDamaged();
}

/// One drawn page, four bytes per pixel with blue first.
typedef PdfPagePixels = ({Uint8List bgra, int width, int height});

/// An open PDF. Only one page is drawn at a time.
abstract interface class PdfPages {
  int get count;

  /// Draws page [index] with its longer side [longSide] pixels long. Every
  /// result is free to be changed. Throws [PdfIsDamaged].
  Future<PdfPagePixels> draw(int index, int longSide);

  Future<void> close();
}

/// Opens PDFs.
abstract interface class PdfReader {
  /// Throws [PdfIsLocked] or [PdfIsDamaged].
  Future<PdfPages> open(String path);
}
