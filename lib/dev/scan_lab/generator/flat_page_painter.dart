import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'scene_spec.dart';
import 'seeded_random.dart';

/// Colours of printed test pages. These are ink and paper, not app colours.
const Color _paper = Color(0xFFFCFCFA);
const Color _ink = Color(0xFF1B1B1F);
const Color _greyInk = Color(0xFF6A6A70);
const Color _blueInk = Color(0xFF1F3FA8);
const Color _redInk = Color(0xFFC0202A);
const Color _greenInk = Color(0xFF1E7A46);

/// Draws one clean page and returns its RGBA pixels.
///
/// Text needs the UI engine, so this runs on the main isolate. It is only used
/// by tests and Scan Lab.
Future<Uint8List> paintFlatPage(PageKind kind, int seed) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Size size = Size(kind.width.toDouble(), kind.height.toDouble());
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(Offset.zero & size, Paint()..color = _paper);
  _PagePainter(canvas, size, SeededRandom(seed)).paint(kind);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(kind.width, kind.height);
  final ByteData? data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

class _PagePainter {
  _PagePainter(this.c, this.s, this.r);

  final Canvas c;
  final Size s;
  final SeededRandom r;

  static const List<String> _words = <String>[
    'account', 'after', 'agreement', 'amount', 'balance', 'before', 'between',
    'by', 'city', 'contract', 'copy', 'date', 'delivery', 'during', 'each',
    'following', 'for', 'from', 'general', 'house', 'in', 'interest', 'issued',
    'letter', 'must', 'notice', 'number', 'of', 'office', 'on', 'order',
    'paid', 'payment', 'period', 'please', 'received', 'record', 'return',
    'service', 'signed', 'street', 'terms', 'the', 'this', 'to', 'total',
    'under', 'value', 'with', 'within', //
  ];

  void paint(PageKind kind) {
    switch (kind) {
      case PageKind.letter:
        _letter();
      case PageKind.invoice:
        _invoice();
      case PageKind.receipt:
        _receipt();
      case PageKind.idCard:
        _idCard();
      case PageKind.form:
        _form();
      case PageKind.photoPage:
        _photoPage();
      case PageKind.nearlyBlank:
        _text('Page ${2 + r.nextInt(40)}', s.width / 2 - 40, s.height - 130, 26,
            color: _greyInk);
        _text(_sentence(5), 120, 150, 28);
      case PageKind.framed:
        _framed();
      case PageKind.magazine:
        _magazine();
    }
  }

  String _sentence(int words) {
    final String text = <String>[
      for (int i = 0; i < words; i++) r.pick(_words),
    ].join(' ');
    return '${text[0].toUpperCase()}${text.substring(1)}.';
  }

  double _text(
    String text,
    double x,
    double y,
    double size, {
    Color color = _ink,
    bool bold = false,
    double? width,
    TextAlign align = TextAlign.left,
  }) {
    final TextPainter p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1.4,
          fontFamily: 'Inter',
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: width ?? 0, maxWidth: width ?? double.infinity);
    p.paint(c, Offset(x, y));
    final double height = p.height;
    p.dispose();
    return height;
  }

  void _line(double x1, double y1, double x2, double y2, [double w = 2]) {
    c.drawLine(
      Offset(x1, y1),
      Offset(x2, y2),
      Paint()
        ..color = _ink
        ..strokeWidth = w,
    );
  }

  double _paragraphs(double y, double bottom, {double size = 26}) {
    while (y < bottom) {
      y += _text(
        <String>[for (int i = 0; i < 4; i++) _sentence(9 + r.nextInt(9))].join(' '),
        120, y, size, width: s.width - 240, //
      );
      y += 34;
    }
    return y;
  }

  void _signature(double x, double y, Color color) {
    final Path path = Path()..moveTo(x, y);
    for (int i = 0; i < 7; i++) {
      path.relativeCubicTo(
        r.range(4, 20), -r.range(20, 80), r.range(18, 40), r.range(10, 70), //
        r.range(30, 48), r.range(-22, 22),
      );
    }
    c.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _letter() {
    _text('Northgate Office Services', 120, 110, 40, bold: true);
    _text('${1 + r.nextInt(200)} Example Street', 120, 175, 24, color: _greyInk);
    _text('Reference ${100000 + r.nextInt(899999)}', 120, 300, 26);
    _paragraphs(400, 1230);
    _signature(130, 1590, _blueInk);
  }

  void _invoice() {
    _text('INVOICE', 120, 110, 60, bold: true);
    _text('No. ${10000 + r.nextInt(89999)}', 860, 130, 28);
    _line(120, 250, s.width - 120, 250, 4);
    _text(_sentence(8), 120, 280, 24, width: 600);
    const List<double> columns = <double>[120, 680, 840, 980, 1120];
    double y = 440;
    c.drawRect(
      Rect.fromLTRB(columns.first, y, columns.last, y + 60),
      Paint()..color = const Color(0xFFD9DEE8),
    );
    double total = 0;
    for (int row = 0; row < 16; row++) {
      _line(columns.first, y, columns.last, y);
      final double price = (100 + r.nextInt(20000)) / 100;
      final int count = 1 + r.nextInt(9);
      final List<String> cells = row == 0
          ? <String>['Item', 'Count', 'Price', 'Sum']
          : <String>[
              '${r.pick(_words)} ${r.pick(_words)}', '$count',
              price.toStringAsFixed(2), (price * count).toStringAsFixed(2), //
            ];
      if (row > 0) total += price * count;
      for (int i = 0; i < 4; i++) {
        _text(cells[i], columns[i] + 12, y + 12, 24, bold: row == 0);
      }
      y += 60;
    }
    _line(columns.first, y, columns.last, y);
    for (final double x in columns) {
      _line(x, 440, x, y);
    }
    _text('Total ${total.toStringAsFixed(2)}', 800, y + 30, 38, bold: true);
  }

  void _receipt() {
    _text('CORNER SHOP', 0, 70, 44, bold: true, width: s.width, align: TextAlign.center);
    double y = 190;
    for (int i = 0; i < 26; i++) {
      _text(r.pick(_words).toUpperCase(), 50, y, 26);
      _text(((50 + r.nextInt(5000)) / 100).toStringAsFixed(2), 450, y, 26);
      y += 46;
    }
    _line(50, y + 10, s.width - 50, y + 10, 3);
    _text('TOTAL', 50, y + 30, 44, bold: true);
    double x = 60;
    while (x < s.width - 60) {
      final double w = 2.0 + r.nextInt(6);
      c.drawRect(Rect.fromLTWH(x, y + 130, w, 90), Paint()..color = _ink);
      x += w + 2 + r.nextInt(7);
    }
  }

  void _idCard() {
    final Rect all = Offset.zero & s;
    c.drawRect(
      all,
      Paint()
        ..shader = ui.Gradient.linear(
          all.topLeft,
          all.bottomRight,
          const <Color>[Color(0xFFBFD8EE), Color(0xFFE9DDEB)],
        ),
    );
    _text('SAMPLE CARD', 60, 40, 54, bold: true, color: _blueInk);
    c.drawRect(const Rect.fromLTWH(60, 170, 340, 430), Paint()..color = const Color(0xFF9FB0BF));
    c.drawCircle(const Offset(230, 330), 90, Paint()..color = const Color(0xFFD9A98A));
    c.drawOval(const Rect.fromLTWH(90, 440, 280, 260), Paint()..color = const Color(0xFF43546B));
    c.drawRect(const Rect.fromLTWH(60, 600, 340, 110), Paint()..color = const Color(0xFFCCDCEA));
    double y = 180;
    for (final String label in <String>['Name', 'Number', 'Valid until', 'Issued by']) {
      _text(label, 460, y, 26, color: _greyInk);
      _text('${r.pick(_words).toUpperCase()} ${1000 + r.nextInt(8999)}', 460, y + 34, 40, bold: true);
      y += 120;
    }
    _text('<<<<${10000000 + r.nextInt(89999999)}<<SAMPLE<<<<<<', 60, 725, 44);
  }

  void _form() {
    _text('Application form', 120, 100, 46, bold: true);
    double y = 230;
    for (int i = 0; i < 11; i++) {
      _text(r.pick(_words), 120, y, 24, color: _greyInk);
      c.drawRect(
        Rect.fromLTWH(420, y - 8, 700, 60),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _text(_sentence(3), 440, y, 28, color: _blueInk);
      y += 92;
    }
    _text(_sentence(12), 120, 1300, 26, color: _redInk, width: 700);
    _text(_sentence(12), 120, 1390, 26, color: _greenInk, width: 700);
    _signature(140, 1600, _blueInk);
    c.save();
    c.translate(930, 1450);
    c.rotate(r.range(-0.4, 0.4));
    final Paint stamp = Paint()
      ..color = _redInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    c.drawCircle(Offset.zero, 145, stamp);
    c.drawCircle(Offset.zero, 118, stamp..strokeWidth = 4);
    _text('APPROVED', -100, -28, 38, bold: true, color: _redInk);
    c.restore();
  }

  /// Blocks of colour and pictures that run off the page, with text columns.
  void _magazine() {
    Color any(double low, double high) => HSVColor.fromAHSV(
      1, r.range(0, 360), r.range(0, 0.8), r.range(low, high), //
    ).toColor();
    void picture(Rect a) {
      c.save();
      c.clipRect(a);
      c.drawRect(
        a,
        Paint()
          ..shader = ui.Gradient.linear(a.topLeft, a.bottomRight, <Color>[
            any(0.05, 0.9), any(0.05, 0.9), //
          ]),
      );
      for (int i = 0; i < 14; i++) {
        final Offset at = Offset(r.range(a.left, a.right), r.range(a.top, a.bottom));
        final double size = r.range(20, a.width * 0.35);
        final Paint paint = Paint()..color = any(0, 1).withValues(alpha: 0.8);
        if (i.isEven) {
          c.drawOval(Rect.fromCenter(center: at, width: size * 1.6, height: size), paint);
        } else {
          c.drawRect(Rect.fromCenter(center: at, width: size, height: size * 1.4), paint);
        }
      }
      c.restore();
    }

    final double w = s.width, h = s.height;
    if (r.nextInt(3) == 0) c.drawRect(Offset.zero & s, Paint()..color = any(0.75, 1));
    double top = 70;
    if (r.nextInt(2) == 0) {
      c.drawRect(Rect.fromLTWH(0, 0, w, r.range(60, 240)), Paint()..color = any(0.1, 0.9));
      top = 270;
    }
    top += _text(_sentence(4), 70, top, r.range(50, 110), bold: true, color: any(0, 0.6), width: w - 140);
    final int columns = 2 + r.nextInt(2);
    final double wide = (w - 140) / columns;
    for (int k = 0; k < columns; k++) {
      double y = top + 30;
      while (y < h - 180) {
        y += _text(
          <String>[for (int i = 0; i < 5; i++) _sentence(8 + r.nextInt(6))].join(' '),
          70 + k * wide, y, 20, width: wide - 30, //
        );
        y += 14;
      }
    }
    for (int i = 0; i < 2 + r.nextInt(3); i++) {
      final double pw = r.range(0.3, 0.75) * w, ph = r.range(0.12, 0.4) * h;
      // Most pictures touch a side of the sheet or run off it.
      final bool right = r.nextInt(2) == 0, bleed = r.nextInt(3) != 0;
      final double x = bleed ? (right ? w - pw : 0) : r.range(60, w - pw - 60);
      picture(Rect.fromLTWH(x, r.nextInt(3) == 0 ? h - ph : r.range(top, h - ph), pw, ph));
    }
  }

  void _framed() {
    final double inset = r.range(60, 190);
    final Rect frame = Rect.fromLTRB(
      inset, inset, s.width - inset, s.height - inset * r.range(0.8, 1.6), //
    );
    if (r.nextInt(3) == 0) {
      // A dark cover block with light text.
      c.drawRect(frame, Paint()..color = const Color(0xFF2B4A63));
      _text(_sentence(3), frame.left + 60, frame.top + 160, 60,
          color: _paper, bold: true, width: frame.width - 120);
      return;
    }
    c.drawRect(
      frame,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = r.range(6, 22),
    );
    _text(_sentence(3), frame.left + 60, frame.top + 80, 46, bold: true, width: frame.width - 120);
    double y = frame.top + 320;
    while (y < frame.bottom - 120) {
      _line(frame.left + 60, y, frame.right - 60, y, 3);
      _text(_sentence(5), frame.left + 70, y + 14, 26, width: frame.width - 140);
      y += 110;
    }
  }

  void _photoPage() {
    _text(_sentence(4), 120, 110, 44, bold: true);
    const Rect photo = Rect.fromLTWH(120, 240, 1000, 620);
    c.save();
    c.clipRect(photo);
    c.drawRect(
      photo,
      Paint()
        ..shader = ui.Gradient.linear(
          photo.topCenter,
          photo.bottomCenter,
          const <Color>[Color(0xFF4D86C6), Color(0xFFF0C58A)],
        ),
    );
    for (int i = 0; i < 4; i++) {
      final double peak = photo.top + r.range(120, 380);
      final double x = photo.left + r.range(0, 1000);
      c.drawPath(
        Path()
          ..moveTo(x - 420, photo.bottom)
          ..lineTo(x, peak)
          ..lineTo(x + 420, photo.bottom)
          ..close(),
        Paint()..color = Color.lerp(const Color(0xFF24452F), const Color(0xFF7C6A55), i / 4)!,
      );
    }
    c.drawCircle(Offset(photo.left + r.range(150, 850), 340), 46, Paint()..color = const Color(0xFFFFF2C2));
    c.restore();
    _paragraphs(910, 1480);
  }
}

