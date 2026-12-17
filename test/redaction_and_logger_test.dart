import 'dart:io';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/logging/redaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppLogger.resetInstance);

  group('redact()', () {
    test('redacts emails, phones, JWTs, bearer tokens, and pin/password', () {
      expect(redact('User alex.morgan@example.com signed in'), 'User [EMAIL] signed in');
      expect(redact('Call +1 (415) 555-0198 or 9876543210'), 'Call [PHONE] or [PHONE]');
      expect(redact('Pin pin=1234 password: "secret_pw"'), 'Pin pin=[SECRET] password: [SECRET]');
      expect(redact('Auth Bearer ya29.abc_DEF-123/xyz='), 'Auth Bearer [TOKEN]');
      expect(
        redact('JWT eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.abc123signature'),
        'JWT [TOKEN]',
      );
      // Preserves ISO date without false phone match
      expect(redact('Date 2026-12-16'), 'Date 2026-12-16');
    });

    test('redacts Windows and Android paths with spaces and quoted paths', () {
      const String winWithSpaces =
          r'Open failed at C:\Users\Alex Morgan\My Documents\Tax 2026.pdf';
      final String redactedWin = redact(winWithSpaces);
      expect(redactedWin, isNot(contains('Alex Morgan')));
      expect(redactedWin, isNot(contains('Tax 2026.pdf')));
      expect(redactedWin, contains('[PATH]'));

      const String androidWithSpaces =
          'Write error in /storage/emulated/0/My Scans/Client Contract.pdf\nRetry';
      final String redactedAndroid = redact(androidWithSpaces);
      expect(redactedAndroid, isNot(contains('My Scans')));
      expect(redactedAndroid, isNot(contains('Client Contract.pdf')));
      expect(redactedAndroid, 'Write error in [PATH]\nRetry');

      const String androidInParens =
          'Failed (/storage/emulated/0/My Scans/Client Contract.pdf) now';
      expect(redact(androidInParens), 'Failed ([PATH]) now');

      final String fsMsg = const FileSystemException(
        'Cannot open file',
        r'C:\Users\Alex Morgan\Private Folder\scan.jpg',
      ).toString();
      final String redactedFs = redact(fsMsg);
      expect(redactedFs, isNot(contains('Private Folder')));
      expect(redactedFs, isNot(contains('scan.jpg')));

      // Quoted string containing separator regardless of length is redacted
      expect(redact("path 'a/b' failed"), "path '[PATH]' failed");
      // Any quoted string > 40 chars is redacted
      final String longQuote = '"${'x' * 41}"';
      expect(redact('content $longQuote'), 'content "[REDACTED]"');
    });

    test('redaction is idempotent and redactFields keeps num and bool intact', () {
      const List<String> samples = <String>[
        r'Failed C:\Users\Alex Morgan\My Folder\doc.pdf for alex@example.com pin=2468',
        '/storage/emulated/0/Doc Scanner/a b.pdf Bearer tok123 "long quoted text that exceeds forty characters easily"',
        "FileSystemException: Cannot open file, path = '/data/user/0/my app/secret.db'",
      ];
      for (final String sample in samples) {
        final String once = redact(sample);
        final String twice = redact(once);
        expect(twice, once);
      }

      final Map<String, Object?> fields = redactFields(<String, Object?>{
        'count': 12,
        'sizeMb': 3.5,
        'ok': true,
        'empty': null,
        'path': r'C:\Users\Alex Morgan\file.pdf',
      });
      expect(fields['count'], 12);
      expect(fields['sizeMb'], 3.5);
      expect(fields['ok'], isTrue);
      expect(fields['empty'], isNull);
      expect(fields['path'], '[PATH]');
    });
  });

  group('AppLogger', () {
    test('drops debug and info when release mode is simulated and keeps ring bounded to 300', () {
      final List<String> printed = <String>[];
      final AppLogger releaseLogger = AppLogger(
        isReleaseMode: true,
        debugPrinter: printed.add,
      );

      releaseLogger.d('debug event', <String, Object?>{'n': 1});
      releaseLogger.i('info event', <String, Object?>{'ok': true});
      expect(printed, isEmpty);
      expect(releaseLogger.recentEntries, isEmpty);

      for (int i = 0; i < 305; i++) {
        releaseLogger.w('warn $i', <String, Object?>{'idx': i});
      }
      expect(printed, isEmpty);
      expect(releaseLogger.recentEntries.length, 300);
      expect(releaseLogger.recentEntries.first.message, 'warn 5');
      expect(releaseLogger.recentEntries.last.message, 'warn 304');
    });

    test('debug prints and replaceable global instance resets cleanly', () {
      final List<String> printed = <String>[];
      final AppLogger debugLogger = AppLogger(
        isReleaseMode: false,
        debugPrinter: printed.add,
      );
      AppLogger.instance = debugLogger;
      AppLogger.instance.i('Backup started', <String, Object?>{'files': 12});
      AppLogger.instance.e('Err C:\\Secret\\doc.pdf');

      expect(printed.length, 2);
      expect(printed.first, '[INFO] Backup started {files: 12}');
      expect(printed.last, isNot(contains('Secret')));
      expect(AppLogger.instance.recentEntries.single.level, LogLevel.error);
    });
  });
}
