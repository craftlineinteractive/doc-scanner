/// Compares names the way people read them: digit runs count as numbers, so
/// "Doc 2" comes before "Doc 10".
///
/// Pass names already normalised for case. Returns 0 only for equal strings,
/// which keeps the order total; SQLite needs that of a collation.
int compareNatural(String a, String b) {
  int i = 0;
  int j = 0;
  int zerosTie = 0;
  while (i < a.length && j < b.length) {
    if (_isDigit(a.codeUnitAt(i)) && _isDigit(b.codeUnitAt(j))) {
      final int startA = _skipZeros(a, i);
      final int startB = _skipZeros(b, j);
      final int endA = _digitsEnd(a, startA);
      final int endB = _digitsEnd(b, startB);
      final int byLength = (endA - startA).compareTo(endB - startB);
      if (byLength != 0) return byLength;
      for (int k = 0; k < endA - startA; k++) {
        final int byDigit = a
            .codeUnitAt(startA + k)
            .compareTo(b.codeUnitAt(startB + k));
        if (byDigit != 0) return byDigit;
      }
      if (zerosTie == 0) zerosTie = (startA - i).compareTo(startB - j);
      i = endA;
      j = endB;
      continue;
    }
    final int byUnit = _rank(a.codeUnitAt(i)).compareTo(
      _rank(b.codeUnitAt(j)),
    );
    if (byUnit != 0) return byUnit;
    i++;
    j++;
  }
  final int byRest = (a.length - i).compareTo(b.length - j);
  return byRest != 0 ? byRest : zerosTie;
}

/// A text key whose plain byte order equals [compareNatural].
///
/// Each digit run becomes "0", its length and its digits, so "2" sorts before
/// "10". Dropped leading zeros go to the end, where they only break ties.
String naturalSortKey(String name) {
  final StringBuffer key = StringBuffer();
  final StringBuffer zeros = StringBuffer();
  int i = 0;
  while (i < name.length) {
    if (!_isDigit(name.codeUnitAt(i))) {
      key.writeCharCode(name.codeUnitAt(i));
      i++;
      continue;
    }
    final int start = _skipZeros(name, i);
    final int end = _digitsEnd(name, start);
    key
      ..write('0')
      ..writeCharCode(0x30 + end - start)
      ..write(name.substring(start, end));
    zeros.writeCharCode(0x30 + start - i);
    i = end;
  }
  return '$key\u0001$zeros';
}

/// Puts UTF-16 units in code point order, which is also the UTF-8 byte order.
int _rank(int unit) {
  if (unit < 0xD800) return unit;
  return unit < 0xE000 ? unit + 0x2000 : unit - 0x800;
}

bool _isDigit(int unit) => unit >= 0x30 && unit <= 0x39;

int _skipZeros(String s, int from) {
  int i = from;
  while (i < s.length && s.codeUnitAt(i) == 0x30) {
    i++;
  }
  return i;
}

int _digitsEnd(String s, int from) {
  int i = from;
  while (i < s.length && _isDigit(s.codeUnitAt(i))) {
    i++;
  }
  return i;
}
