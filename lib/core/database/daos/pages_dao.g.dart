// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pages_dao.dart';

// ignore_for_file: type=lint
mixin _$PagesDaoMixin on DatabaseAccessor<AppDatabase> {
  $FoldersTable get folders => attachedDatabase.folders;
  $DocumentsTable get documents => attachedDatabase.documents;
  $PagesTable get pages => attachedDatabase.pages;
  PagesDaoManager get managers => PagesDaoManager(this);
}

class PagesDaoManager {
  final _$PagesDaoMixin _db;
  PagesDaoManager(this._db);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db.attachedDatabase, _db.folders);
  $$DocumentsTableTableManager get documents =>
      $$DocumentsTableTableManager(_db.attachedDatabase, _db.documents);
  $$PagesTableTableManager get pages =>
      $$PagesTableTableManager(_db.attachedDatabase, _db.pages);
}
