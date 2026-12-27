// Drift column `.check(column...)` expressions intentionally reference the
// column getter itself inside the builder definition.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

import 'documents_table.dart';

/// Persistent page metadata table owned by a [Documents] row.
///
/// File paths stored here are always relative to the future file vault root.
@DataClassName('PageRow')
class Pages extends Table {
  TextColumn get id => text()();
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get pageIndex =>
      integer().check(pageIndex.isBiggerOrEqualValue(0))();
  TextColumn get originalRelPath =>
      text().check(originalRelPath.length.isBiggerThanValue(0))();
  TextColumn get processedRelPath => text().nullable()();
  TextColumn get thumbRelPath => text().nullable()();
  IntColumn get widthPx => integer().check(widthPx.isBiggerOrEqualValue(0))();
  IntColumn get heightPx => integer().check(heightPx.isBiggerOrEqualValue(0))();
  IntColumn get sizeBytes =>
      integer().check(sizeBytes.isBiggerOrEqualValue(0))();
  IntColumn get rotationQuarterTurns => integer()
      .withDefault(const Constant<int>(0))
      .check(rotationQuarterTurns.isBetweenValues(0, 3))();
  TextColumn get filterKey =>
      text().withDefault(const Constant<String>('original'))();
  IntColumn get createdAtMs => integer()();

  // Since schema 3: how the page is made again from its original.
  TextColumn get cropCorners => text().nullable()();
  TextColumn get cropShapeKey => text().nullable()();
  RealColumn get contentDegrees => real().nullable()();
  BoolColumn get isFlipped =>
      boolean().withDefault(const Constant<bool>(false))();
  RealColumn get filterStrength => real()
      .withDefault(const Constant<double>(1))
      .check(filterStrength.isBetweenValues(0, 1))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{documentId, pageIndex},
  ];
}
