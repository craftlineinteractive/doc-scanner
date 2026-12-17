import 'package:docscanner/core/config/app_version_info.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/features/app_lock/application/app_lock_providers.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_logger.dart';
import 'support/temp_dir_scope.dart';
import 'support/test_container.dart';

void main() {
  group('test support helpers', () {
    test('FakeLogger captures all levels and redacts sensitive fields', () {
      final FakeLogger logger = FakeLogger();
      logger.d('Debug trace', <String, Object?>{'email': 'user@example.com'});
      logger.i('Info event', <String, Object?>{'count': 3});
      logger.w('Warn path C:\\Users\\Test Name\\secret.pdf');
      logger.e('Error occurred');

      expect(logger.capturedEntries.length, 4);
      expect(logger.ofLevel(LogLevel.debug).single.fields['email'], '[EMAIL]');
      expect(logger.ofLevel(LogLevel.info).single.fields['count'], 3);
      expect(logger.ofLevel(LogLevel.warning).single.message, isNot(contains('secret.pdf')));
      // Ring buffer only retains warning and error entries.
      expect(logger.recentEntries.length, 2);

      logger.clear();
      expect(logger.capturedEntries, isEmpty);
      expect(logger.recentEntries, isEmpty);
    });

    test('TempDirScope creates nested files and deletes them on dispose', () async {
      final TempDirScope scope = await TempDirScope.create();
      final sub = scope.subDir('nested/dir', create: true);
      final file = scope.file('nested/dir/sample.txt', createParents: true);
      await file.writeAsString('ok');

      expect(sub.existsSync(), isTrue);
      expect(file.existsSync(), isTrue);

      await scope.dispose();
      expect(scope.dir.existsSync(), isFalse);
    });

    test('createContainer wires clock, version, logger, and demo overrides', () {
      final FakeLogger logger = FakeLogger();
      final DateTime fixed = DateTime.utc(2026, 11, 4, 9, 30);
      const AppVersionInfo version = AppVersionInfo(
        versionName: '2.3.4',
        buildNumber: '42',
      );

      final container = createContainer(
        withDemo: true,
        fixedNow: fixed,
        versionInfo: version,
        logger: logger,
      );
      addTearDown(container.dispose);

      expect(container.read(clockProvider)(), fixed);
      expect(container.read(appVersionProvider), version);
      expect(container.read(appLoggerProvider), same(logger));
      expect(container.read(homeRepositoryProvider).documents().length, 7);
    });
  });
}
