import 'package:drift/drift.dart';
import 'package:sqlite3/common.dart';

import '../utils/natural_compare.dart';

// `NATURAL` alone is an SQL keyword.
const String _collation = 'NATURAL_ORDER';
const Collate naturalOrder = Collate(_collation);

/// Adds the natural name order to an opened connection.
///
/// Used only in `ORDER BY`. It must never reach the schema or an index: the
/// file has to stay readable by tools that do not register it.
void registerNaturalOrder(CommonDatabase db) {
  db.createCollation(
    name: _collation,
    function: (String? a, String? b) => compareNatural(a ?? '', b ?? ''),
  );
}
