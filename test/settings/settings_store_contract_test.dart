import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/features/settings/data/database_settings_store.dart';
import 'package:docscanner/features/settings/domain/settings_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

/// Behaviour both [SettingsStore] implementations must share.
void _contract(String name, Future<SettingsStore> Function() create) {
  group(name, () {
    late SettingsStore store;
    setUp(() async => store = await create());

    test('writes upsert, null removes and other keys stay', () async {
      await store.write(<String, String?>{'a.one': '1', 'a.two': '2'});
      await store.write(<String, String?>{
        'a.one': 'x',
        'a.two': null,
        'b': '',
      });
      expect(await store.loadAll(), <String, String>{'a.one': 'x', 'b': ''});
    });

    test('one invalid key or value rejects the whole batch', () async {
      await store.write(<String, String?>{'a.one': '1'});
      for (final Map<String, String?> bad in <Map<String, String?>>[
        <String, String?>{'a.one': '2', 'Bad Key': 'x'},
        <String, String?>{'a.one': '2', 'k' * 65: 'x'},
        <String, String?>{'a.one': '2', 'b': 'v' * 4097},
        <String, String?>{'a.one': null, '': null},
      ]) {
        await expectLater(
          store.write(bad),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.failure,
              'failure',
              isA<InvalidDataFailure>(),
            ),
          ),
        );
      }
      expect(await store.loadAll(), <String, String>{'a.one': '1'});
    });

    test('resetExcept keeps only the preserved keys', () async {
      await store.write(<String, String?>{'a': '1', 'b': '2', 'keep.me': '3'});
      await store.resetExcept(<String>{'keep.me', 'not.there'});
      expect(await store.loadAll(), <String, String>{'keep.me': '3'});
    });

    test('watch emits the current values, then each change', () async {
      await store.write(<String, String?>{'a': '1'});
      final Future<void> seen = expectLater(
        store.watch(),
        emitsInOrder(<Object>[
          <String, String>{'a': '1'},
          <String, String>{'a': '2'},
        ]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await store.write(<String, String?>{'a': '2'});
      await seen;
    });
  });
}

void main() {
  _contract('InMemorySettingsStore', () async {
    final InMemorySettingsStore store = InMemorySettingsStore();
    addTearDown(store.dispose);
    return store;
  });
  _contract('DatabaseSettingsStore', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    addTearDown(db.close);
    return DatabaseSettingsStore(db: db, writeQueue: SerialWriteQueue());
  });
}
