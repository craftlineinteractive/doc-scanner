import 'dart:convert';
import 'dart:math';

import 'package:docscanner/core/utils/natural_compare.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numbers in names count as numbers', () {
    final List<String> sorted = <String>[
      'doc 10', 'doc 2', 'doc', 'doc 1', 'doc 02', 'a', '10', '9', //
      'doc 2b', 'doc 2a', 'v1.10', 'v1.9', 'ärger', 'zebra',
      '99999999999999999999999', '100000000000000000000000',
    ]..sort(compareNatural);
    expect(sorted, <String>[
      '9', '10', '99999999999999999999999', '100000000000000000000000', //
      'a', 'doc', 'doc 1', 'doc 2', 'doc 02', 'doc 2a', 'doc 2b', 'doc 10',
      'v1.9', 'v1.10', 'zebra', 'ärger',
    ]);
  });

  test('is a total order, as SQLite needs', () {
    final Random random = Random(7);
    const String letters = '0012a b';
    String word() => String.fromCharCodes(
      List<int>.generate(
        random.nextInt(6),
        (_) => letters.codeUnitAt(random.nextInt(letters.length)),
      ),
    );
    for (int i = 0; i < 20000; i++) {
      final String a = word();
      final String b = word();
      final String c = word();
      expect(compareNatural(a, b).sign, -compareNatural(b, a).sign);
      expect(compareNatural(a, b) == 0, a == b, reason: '"$a" "$b"');
      if (compareNatural(a, b) <= 0 && compareNatural(b, c) <= 0) {
        expect(compareNatural(a, c), lessThanOrEqualTo(0), reason: '$a $b $c');
      }
    }
  });

  test('the database key gives the same order as the comparison', () {
    int byBytes(String a, String b) {
      final List<int> x = utf8.encode(naturalSortKey(a));
      final List<int> y = utf8.encode(naturalSortKey(b));
      for (int i = 0; i < x.length && i < y.length; i++) {
        if (x[i] != y[i]) return x[i].compareTo(y[i]);
      }
      return x.length.compareTo(y.length);
    }

    final Random random = Random(11);
    // With an emoji and a full-width letter: UTF-16 and UTF-8 order differ.
    const List<String> letters = <String>[
      '0', '0', '1', '2', '9', 'a', ' ', '.', 'é', '😀', 'Ａ', //
    ];
    String word() => List<String>.generate(
      random.nextInt(7),
      (_) => letters[random.nextInt(letters.length)],
    ).join();
    for (int i = 0; i < 50000; i++) {
      final String a = word();
      final String b = word();
      expect(
        byBytes(a, b).sign,
        compareNatural(a, b).sign,
        reason: '"$a" "$b"',
      );
    }
  });
}
