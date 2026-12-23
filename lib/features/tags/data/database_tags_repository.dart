import '../../../core/database/app_database.dart';
import '../../../core/database/daos/tags_dao_helper.dart';
import '../../../core/database/database_models.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/serial_write_queue.dart';
import '../domain/persistent_tags_repository.dart';
import '../domain/tag.dart';
import '../domain/tag_rules.dart';

/// Persistent Drift implementation of [PersistentTagsRepository].
///
/// Logs counts and failure codes only — never logs tag names, IDs, or doc titles.
class DatabaseTagsRepository implements PersistentTagsRepository {
  DatabaseTagsRepository({
    required this.db,
    SerialWriteQueue? writeQueue,
    AppClock? clock,
  }) : _queue = writeQueue ?? SerialWriteQueue(),
       _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final SerialWriteQueue _queue;
  final AppClock _clock;

  @override
  bool get isPersistent => true;

  @override
  List<Tag> loadInitialTags() => const <Tag>[];

  @override
  Map<String, Set<String>> loadInitialDocTags() => const <String, Set<String>>{};

  Tag _mapRow(TagRow r) => Tag(
    id: r.id,
    name: r.name,
    colorKey: r.colorKey,
    createdAtMs: r.createdAtMs,
  );

  Future<T> _runSafe<T>(String op, Future<T> Function() action) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      if (error is AppException) rethrow;
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Tags DB operation failed', <String, Object?>{
        'op': op,
        'failure': userMessage(failure).code,
      });
      throw AppException(failure);
    }
  }

  T _unwrapWrite<T>(TagWriteResult<T> res, {required String duplicateMsg}) {
    switch (res) {
      case TagWriteOk<T>(:final value):
        return value;
      case TagWriteDuplicateName<T>():
        throw AppException(AppFailure.validation(duplicateMsg));
      case TagWriteLimitReached<T>():
        throw AppException(
          AppFailure.validation('You can create up to ${TagLimits.maxTags} tags'),
        );
      case TagWriteNotFound<T>():
        throw const AppException(AppFailure.notFound());
      case TagWriteInvalid<T>(:final reason):
        throw AppException(AppFailure.validation(reason));
    }
  }

  @override
  Stream<List<Tag>> watchTags() => db.tagsDao.watchAllTags().map(
    (List<TagRow> rows) => rows.map(_mapRow).toList(),
  );

  @override
  Future<List<Tag>> listTags() => _runSafe('listTags', () async {
    final List<TagRow> rows = await db.tagsDao.watchAllTags().first;
    return rows.map(_mapRow).toList();
  });

  @override
  Future<Tag> createTag({
    String? id,
    required String name,
    required String colorKey,
  }) => _queue.run(
    'tags.create',
    () => _runSafe('createTag', () async {
      final TagWriteResult<TagRow> res = await db.tagsDao.createWithLimit(
        id: id,
        name: name,
        colorKey: colorKey,
        maxTags: TagLimits.maxTags,
        nowMs: _clock().millisecondsSinceEpoch,
      );
      return _mapRow(
        _unwrapWrite(res, duplicateMsg: 'A tag with this name already exists'),
      );
    }),
  );

  @override
  Future<Tag> updateTag(
    String tagId, {
    required String name,
    required String colorKey,
  }) => _queue.run(
    'tags.update',
    () => _runSafe('updateTag', () async {
      final DbWriteResult<TagRow> res = await db.tagsDao.updateTag(
        tagId,
        name: name,
        colorKey: colorKey,
      );
      return switch (res) {
        DbWriteOk<TagRow>(:final value) => _mapRow(value),
        DbWriteDuplicateName<TagRow>() => throw const AppException(
          AppFailure.validation('A tag with this name already exists'),
        ),
        DbWriteNotFound<TagRow>() => throw const AppException(
          AppFailure.notFound(),
        ),
        DbWriteInvalid<TagRow>(:final reason) => throw AppException(
          AppFailure.validation(reason),
        ),
      };
    }),
  );

  @override
  Future<({int deletedCount, List<String> documentIds})> deleteTag(
    String tagId,
  ) => _queue.run(
    'tags.delete',
    () => _runSafe(
      'deleteTag',
      () => db.tagsDao.deleteTagReturningDocs(tagId),
    ),
  );

  @override
  Future<Tag> restoreTag({
    required String id,
    required String name,
    required String colorKey,
    required int createdAtMs,
    required List<String> documentIds,
  }) => _queue.run(
    'tags.restore',
    () => _runSafe('restoreTag', () async {
      final TagWriteResult<TagRow> res = await db.tagsDao.restoreTag(
        id: id,
        name: name,
        colorKey: colorKey,
        createdAtMs: createdAtMs,
        documentIds: documentIds,
        maxTags: TagLimits.maxTags,
        maxPerDocument: TagLimits.maxTagsPerDocument,
      );
      return _mapRow(
        _unwrapWrite(res, duplicateMsg: 'A tag with this name already exists'),
      );
    }),
  );

  @override
  Future<void> dispose() async {}
}
