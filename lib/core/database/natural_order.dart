import 'package:drift/drift.dart';
import 'package:sqlite3/common.dart';

import '../utils/natural_compare.dart';

const String _function = 'natural_key';

/// Sort key that puts "Doc 2" before "Doc 10".
///
/// SQLite works it out once per row and compares the keys itself. A collation
/// would call back into Dart for every comparison, which took about 250 ms for
/// 3,000 documents.
Expression<String> naturalOrderKey(Expression<String> name) =>
    FunctionCallExpression<String>(_function, <Expression<Object>>[name]);

/// Adds the natural name order to an opened connection.
///
/// Used only in `ORDER BY`. It must never reach the schema or an index: the
/// file has to stay readable by tools that do not register it.
void registerNaturalOrder(CommonDatabase db) {
  db.createFunction(
    functionName: _function,
    argumentCount: const AllowedArgumentCount(1),
    deterministic: true,
    function: (SqliteArguments args) =>
        naturalSortKey(args[0]?.toString() ?? ''),
  );
}
