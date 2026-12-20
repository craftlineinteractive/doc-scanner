import 'dart:io';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/path_validator.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/storage_check.dart' as core_check;
import 'package:docscanner/features/system_states/domain/storage_check.dart'
    as reexported_check;
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';

void main() {
  const String docId = '0123456789abcdef0123456789abcdef';
  const String pageId = 'fedcba9876543210fedcba9876543210';

  group('VaultLayout builders and strict parser', () {
    test('round-trips all supported path kinds with POSIX slashes even on Windows', () {
      for (final String ext in kAllowedPageExtensions) {
        final String orig = VaultLayout.pageOriginal(docId, pageId, ext);
        expect(orig, 'docs/$docId/${pageId}_orig.$ext');
        expect(orig.contains(r'\'), isFalse);

        final VaultPath? parsedOrig = VaultLayout.parse(orig);
        expect(parsedOrig?.kind, VaultPathKind.pageOriginal);
        expect(parsedOrig?.docId, docId);
        expect(parsedOrig?.pageId, pageId);
        expect(parsedOrig?.ext, ext);
        expect(parsedOrig?.isPageFile, isTrue);

        final String proc = VaultLayout.pageProcessed(docId, pageId, ext);
        expect(proc, 'docs/$docId/${pageId}_proc.$ext');
        final VaultPath? parsedProc = VaultLayout.parse(proc);
        expect(parsedProc?.kind, VaultPathKind.pageProcessed);
        expect(parsedProc?.ext, ext);
      }

      final String thumb = VaultLayout.pageThumb(docId, pageId);
      expect(thumb, 'thumbs/$docId/$pageId.jpg');
      final VaultPath? parsedThumb = VaultLayout.parse(thumb);
      expect(parsedThumb?.kind, VaultPathKind.pageThumb);
      expect(parsedThumb?.docId, docId);
      expect(parsedThumb?.pageId, pageId);
      expect(parsedThumb?.ext, 'jpg');

      final String dir = VaultLayout.documentDir(docId);
      expect(dir, 'docs/$docId');
      expect(VaultLayout.parse(dir)?.kind, VaultPathKind.documentDir);

      final String tmp = VaultLayout.tempPath('0123456789abcdef');
      expect(tmp, 'tmp/0123456789abcdef.part');
      expect(VaultLayout.parse(tmp)?.kind, VaultPathKind.tempFile);

      final String exp = VaultLayout.exportPath('report_2026.pdf');
      expect(exp, 'exports/report_2026.pdf');
      expect(VaultLayout.parse(exp)?.kind, VaultPathKind.exportFile);

      final String bak = VaultLayout.backupPath('backup_1.dsbak');
      expect(bak, 'backups/backup_1.dsbak');
      expect(VaultLayout.parse(bak)?.kind, VaultPathKind.backupFile);

      expect(VaultLayout.parse(VaultLayout.markerPath)?.kind, VaultPathKind.marker);
    });

    test('rejects invalid extensions, uppercase hex IDs, wrong lengths, and bad areas', () {
      expect(
        VaultLayout.parse('docs/$docId/${pageId}_orig.gif'),
        isNull,
      );
      expect(
        VaultLayout.parse('thumbs/$docId/$pageId.png'),
        isNull,
      );
      expect(
        VaultLayout.parse('docs/${docId.toUpperCase()}/${pageId}_orig.jpg'),
        isNull,
      );
      expect(
        VaultLayout.parse('docs/${docId.substring(0, 31)}/${pageId}_orig.jpg'),
        isNull,
      );
      expect(
        VaultLayout.parse('docs/${docId}00/${pageId}_orig.jpg'),
        isNull,
      );
      expect(
        VaultLayout.parse('unknown/$docId/${pageId}_orig.jpg'),
        isNull,
      );
      expect(
        VaultLayout.parse('docs/$docId/${pageId}_orig.jpg/extra'),
        isNull,
      );
      expect(
        () => VaultLayout.pageOriginal('short', pageId, 'jpg'),
        throwsArgumentError,
      );
      expect(
        () => VaultLayout.pageOriginal(docId, pageId, 'bmp'),
        throwsArgumentError,
      );
      expect(IdGenerator().nextId().length, 32);
    });
  });

  group('validateRelPath hostile input suite (35+ hostile inputs)', () {
    final List<String> hostileInputs = <String>[
      '', // empty
      'a' * 241, // over 240 chars
      'docs\\$docId\\${pageId}_orig.jpg', // backslash
      '/docs/$docId/${pageId}_orig.jpg', // leading slash
      'docs/$docId/', // trailing slash
      'C:docs/file.jpg', // Windows drive relative
      r'C:\Windows\System32\cmd.exe', // Windows drive absolute
      'd:/secret/a.jpg', // Windows drive forward slash
      '.', // dot
      '..', // dot-dot
      './docs/$docId/${pageId}_orig.jpg', // leading dot segment
      'docs/../thumbs/$docId/$pageId.jpg', // traversal
      'docs/$docId/..', // trailing dot-dot
      'docs//$docId/${pageId}_orig.jpg', // double slash
      'docs/$docId/${pageId}_orig.jpg\x00.png', // NUL byte
      'docs/\x07bad/${pageId}_orig.jpg', // BEL control char
      'docs/\n${pageId}_orig.jpg', // newline
      'docs/\r${pageId}_orig.jpg', // carriage return
      'docs/\x7F/${pageId}_orig.jpg', // DEL control char
      'docs/%2e%2e/${pageId}_orig.jpg', // percent encoded ..
      'docs/%2E%2E/${pageId}_orig.jpg', // uppercase percent ..
      'docs/%2f${pageId}_orig.jpg', // percent slash
      'docs/%5c${pageId}_orig.jpg', // percent backslash
      'docs/%00/${pageId}_orig.jpg', // percent NUL
      'docs/%252e/${pageId}_orig.jpg', // double percent encode
      'docs/\uFF0F${pageId}_orig.jpg', // fullwidth slash lookalike
      'docs/\uFF3C${pageId}_orig.jpg', // fullwidth backslash lookalike
      'docs/\u2044${pageId}_orig.jpg', // fraction slash
      'docs/\u2215${pageId}_orig.jpg', // division slash
      'docs/\u2024\u2024/${pageId}_orig.jpg', // dot leader lookalike
      'docs/\u2025/${pageId}_orig.jpg', // two dot leader
      'docs/\uFE52/${pageId}_orig.jpg', // small full stop
      'docs/\uFF0E/${pageId}_orig.jpg', // fullwidth full stop
      'docs/\u3002/${pageId}_orig.jpg', // ideographic full stop
      'docs/${docId}_trailing /${pageId}_orig.jpg', // trailing space segment
      'docs/$docId./${pageId}_orig.jpg', // trailing dot segment
      'docs/${'a' * 101}/${pageId}_orig.jpg', // segment over 100 chars
    ];

    test('rejects all ${hostileInputs.length} hostile strings in validator and parser', () {
      expect(hostileInputs.length, greaterThanOrEqualTo(30));
      for (final String bad in hostileInputs) {
        final PathValidationResult result = validateRelPath(bad);
        expect(
          result.isValid,
          isFalse,
          reason: 'Validator unexpectedly accepted hostile input: $bad',
        );
        expect(
          VaultLayout.parse(bad),
          isNull,
          reason: 'Parser unexpectedly accepted hostile input: $bad',
        );
      }
    });
  });

  group('storage_check move & re-export', () {
    test('core and legacy re-export agree across known and null free space', () {
      expect(core_check.hasEnoughSpace(50, 100), isTrue);
      expect(reexported_check.hasEnoughSpace(50, 100), isTrue);
      expect(core_check.hasEnoughSpace(60, 100), isFalse);
      expect(reexported_check.shortfallMb(60, 100), 10);
      expect(core_check.hasEnoughSpace(50000, null), isTrue);
      expect(core_check.shortfallMb(50000, null), 0);
      expect(core_check.hasEnoughSpaceBytes(1024, null), isTrue);
      expect(
        core_check.hasEnoughSpaceBytes(
          1024,
          core_check.kDefaultStorageReserveBytes + 1024,
        ),
        isTrue,
      );
      expect(
        core_check.hasEnoughSpaceBytes(
          1025,
          core_check.kDefaultStorageReserveBytes + 1024,
        ),
        isFalse,
      );
    });
  });

  group('AppDirectories lazy init & marker version check', () {
    late TempDirScope scope;

    setUp(() async {
      scope = await TempDirScope.create(prefix: 'app_dirs_');
    });

    tearDown(() async {
      await scope.dispose();
    });

    test('creates vault/.vault-v1 containing 1 and rejects mismatched marker version', () async {
      final AppDirectories dirs = AppDirectories.fromRoots(
        supportDir: scope.subDir('support', create: true),
        cacheDir: scope.subDir('cache', create: true),
      );
      expect(await dirs.vaultDir.exists(), isFalse);
      await dirs.ensureVaultInitialized();
      expect(await dirs.vaultDir.exists(), isTrue);
      expect(await dirs.markerFile.readAsString(), kVaultLayoutVersionText);

      // Re-running init is a safe no-op.
      await dirs.ensureVaultInitialized();

      // Corrupt/future version triggers unsupported failure.
      await File(dirs.markerFile.path).writeAsString('99');
      final AppDirectories freshDirs = AppDirectories.fromRoots(
        supportDir: scope.subDir('support'),
        cacheDir: scope.subDir('cache'),
      );
      await expectLater(
        freshDirs.ensureVaultInitialized(),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is UnsupportedFailure,
          ),
        ),
      );
    });
  });
}
