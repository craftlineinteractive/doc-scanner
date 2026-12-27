import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Explicit domain files temporarily importing Flutter UI types.
const Set<String> _allowedDomainUiImports = <String>{
  'lib/features/annotation/domain/annotation_palette.dart', // remove as logic is built
  'lib/features/pdf_tools/domain/pdf_tool.dart', // remove as logic is built
  'lib/features/scan_review/domain/scan_filter.dart', // remove as logic is built
};

/// Explicit presentation files temporarily importing `data/` mock sources.
const Set<String> _allowedPresentationDataImports = <String>{
  'lib/features/legal/presentation/screens/legal_screen.dart', // remove as logic is built
  'lib/features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart', // remove as logic is built
  'lib/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart', // remove as logic is built
  'lib/features/pdf_tools/presentation/sheets/pdf_toolkit_drawer.dart', // remove as logic is built
  'lib/features/premium/presentation/screens/premium_screen.dart', // remove as logic is built
  'lib/features/premium/presentation/widgets/premium_features_card.dart', // remove as logic is built
};

/// Explicit application files temporarily importing concrete `data/` classes.
const Set<String> _allowedApplicationDataImports = <String>{
  'lib/features/camera/application/photo_size_provider.dart', // remove as logic is built
  'lib/features/help/application/help_providers.dart', // remove as logic is built
  'lib/features/home/application/home_providers.dart', // remove as logic is built
  'lib/features/ocr_languages/application/ocr_language_providers.dart', // remove as logic is built
  'lib/features/settings/application/settings_provider.dart', // remove as logic is built
};

/// Only explicitly listed `database_*.dart` files under `lib/features/*/data/`
/// may import `core/database/` DAOs/AppDatabase or `core/storage/vault.dart`.
const Set<String> _allowedDatabaseDataFiles = <String>{
  'lib/features/document_viewer/data/database_stored_pages.dart',
  'lib/features/home/data/database_library_ops.dart',
  'lib/features/home/data/database_library_repository.dart',
  'lib/features/library/data/database_thumbnail_repository.dart',
  'lib/features/scan_review/data/database_scan_saver.dart',
  'lib/features/settings/data/database_settings_store.dart',
  'lib/features/tags/data/database_tags_repository.dart',
  'lib/features/trash/data/database_trash_repository.dart',
};

final RegExp _directivePattern = RegExp(
  r'''(?:^|\n)\s*(?:import|export)\s+['"]([^'"]+)['"]''',
);
final RegExp _pathProviderCallsPattern = RegExp(
  r'\b(?:getApplicationSupportDirectory|getApplicationCacheDirectory|getApplicationDocumentsDirectory|getTemporaryDirectory)\b',
);
final RegExp _vaultLiteralPattern = RegExp(
  r'''(?:'(?:\\.|[^'\\\r\n])*(?:\.vault|vault/)(?:\\.|[^'\\\r\n])*'|"(?:\\.|[^"\\\r\n])*(?:\.vault|vault/)(?:\\.|[^"\\\r\n])*")''',
);
final RegExp _rawFreeMbReadPattern = RegExp(
  r'\.(?:read|watch|listen)\(\s*storageFreeMbProvider\b',
);

String _toPosix(String path) => path.replaceAll('\\', '/');

String _stripComments(String source) {
  final String withoutBlock = source.replaceAll(
    RegExp(r'/\*[\s\S]*?\*/'),
    '',
  );
  return withoutBlock.replaceAll(RegExp(r'//.*'), '');
}

List<String> _extractImports(String source, String importerPath) {
  final String cleaned = _stripComments(source);
  final List<String> resolved = <String>[];
  for (final RegExpMatch match in _directivePattern.allMatches(cleaned)) {
    final String? rawUri = match.group(1);
    if (rawUri == null || rawUri.isEmpty) {
      continue;
    }
    if (rawUri.startsWith('package:docscanner/')) {
      resolved.add('lib/${rawUri.substring('package:docscanner/'.length)}');
    } else if (rawUri.startsWith('package:') || rawUri.startsWith('dart:')) {
      resolved.add(rawUri);
    } else {
      resolved.add(Uri.parse(importerPath).resolve(rawUri).path);
    }
  }
  return resolved;
}

void _assertViolationsMatchAllowlist({
  required String ruleName,
  required Set<String> actual,
  required Set<String> allowlist,
}) {
  final List<String> unexpected = actual.difference(allowlist).toList()..sort();
  final List<String> stale = allowlist.difference(actual).toList()..sort();
  expect(
    unexpected,
    isEmpty,
    reason:
        '$ruleName: new architectural violations found: ${unexpected.join(', ')}',
  );
  expect(
    stale,
    isEmpty,
    reason:
        '$ruleName: remove fixed files from allowlist: ${stale.join(', ')}',
  );
}

void main() {
  test('enforces layer boundaries, vault rules, and clean allowlists across lib/', () {
    final Directory libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final List<File> dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();

    final Set<String> domainViolations = <String>{};
    final Set<String> presentationViolations = <String>{};
    final Set<String> nonWiringDataViolations = <String>{};
    final Set<String> actualDatabaseDataFiles = <String>{};
    final List<String> dbBoundaryViolations = <String>[];
    final List<String> storageBoundaryViolations = <String>[];

    for (final File file in dartFiles) {
      final String path = _toPosix(file.path);
      final String source = file.readAsStringSync();
      final String stripped = _stripComments(source);
      final List<String> imports = _extractImports(source, path);

      // Database layer boundaries
      if (path.startsWith('lib/core/database/')) {
        if (imports.any((String target) => target.contains('lib/features/'))) {
          dbBoundaryViolations.add('$path imports from lib/features/');
        }
        for (final String target in imports) {
          if (target.contains('core/storage/') &&
              !target.endsWith('core/storage/vault_layout.dart')) {
            dbBoundaryViolations.add(
              '$path imports non-layout core/storage file: $target',
            );
          }
        }
      }

      final bool isAllowedFeatureDbFile =
          _allowedDatabaseDataFiles.contains(path);
      final bool canImportDbInternals =
          path.startsWith('lib/core/database/') ||
          path.startsWith('lib/app/providers/') ||
          path.startsWith('lib/dev/') ||
          isAllowedFeatureDbFile;
      final bool importsDbImpl = imports.any(
        (String target) =>
            target.contains('core/database/app_database.dart') ||
            target.contains('core/database/daos/') ||
            target.contains('core/database/database_opener.dart') ||
            target.contains('core/database/database_provider.dart') ||
            target.contains('core/database/database_selftest.dart'),
      );
      if (importsDbImpl && isAllowedFeatureDbFile) {
        actualDatabaseDataFiles.add(path);
      }
      if (!path.startsWith('lib/dev/') &&
          imports.any((String target) => target.contains('trash_dev_aging'))) {
        dbBoundaryViolations.add(
          '$path imports trash_dev_aging (restricted to lib/dev/ and tests)',
        );
      }
      if (!canImportDbInternals) {
        if (importsDbImpl) {
          dbBoundaryViolations.add('$path imports database/DAO directly');
        }
        final bool isFailureMapper = path == 'lib/core/errors/app_failure.dart';
        if (!isFailureMapper &&
            imports.any(
              (String target) =>
                  target.startsWith('package:drift/') ||
                  target.startsWith('package:drift_flutter/') ||
                  target.startsWith('package:sqlite3/'),
            )) {
          dbBoundaryViolations.add('$path imports drift/sqlite3 directly');
        }
      }

      // Vault / storage layer rules (a)-(f) + direct storageFreeMbProvider check
      final bool isPathProviderAllowed =
          (path.startsWith('lib/core/storage/') &&
              path != 'lib/core/storage/vault_layout.dart' &&
              path != 'lib/core/storage/path_validator.dart') ||
          path == 'lib/core/database/database_opener.dart';
      if (!isPathProviderAllowed) {
        if (imports.any((String t) => t.startsWith('package:path_provider/')) ||
            _pathProviderCallsPattern.hasMatch(stripped)) {
          storageBoundaryViolations.add(
            '$path imports or calls path_provider outside allowed storage/db opener',
          );
        }
      }

      if (path.startsWith('lib/core/storage/') &&
          imports.any((String t) => t.contains('lib/features/'))) {
        storageBoundaryViolations.add('$path imports from lib/features/');
      }

      if (path == 'lib/core/storage/vault_layout.dart' ||
          path == 'lib/core/storage/path_validator.dart') {
        final bool badPureImport = imports.any(
          (String t) =>
              t.startsWith('dart:io') ||
              t.startsWith('package:flutter') ||
              (!t.startsWith('package:path/') &&
                  !t.startsWith('dart:') &&
                  t != 'lib/core/storage/path_validator.dart'),
        );
        if (badPureImport) {
          storageBoundaryViolations.add(
            '$path must stay pure Dart (no dart:io or Flutter): $imports',
          );
        }
      }

      final bool canImportVaultImpl =
          path.startsWith('lib/core/storage/') ||
          path.startsWith('lib/app/providers/') ||
          path.startsWith('lib/dev/') ||
          isAllowedFeatureDbFile;
      final bool importsVaultImpl = imports.any(
        (String t) =>
            t.endsWith('core/storage/vault.dart') ||
            t.endsWith('core/storage/vault_file_ops.dart'),
      );
      if (importsVaultImpl && isAllowedFeatureDbFile) {
        actualDatabaseDataFiles.add(path);
      }
      if (!canImportVaultImpl && importsVaultImpl) {
        storageBoundaryViolations.add(
          '$path imports vault.dart or vault_file_ops.dart directly',
        );
      }

      if (!path.startsWith('lib/core/storage/') &&
          _vaultLiteralPattern.hasMatch(stripped)) {
        storageBoundaryViolations.add(
          '$path contains raw .vault or vault/ path literal outside core/storage',
        );
      }

      if (path !=
              'lib/features/system_states/application/system_state_providers.dart' &&
          _rawFreeMbReadPattern.hasMatch(stripped)) {
        storageBoundaryViolations.add(
          '$path reads storageFreeMbProvider directly; use effectiveFreeMbProvider',
        );
      }

      // Layer isolation checks
      if (path.contains('/domain/')) {
        final bool badDomainImport = imports.any(
          (String target) =>
              (target.startsWith('package:flutter/') &&
                  target != 'package:flutter/foundation.dart') ||
              target.contains('/presentation/') ||
              target.contains('/data/') ||
              target.contains('/application/'),
        );
        if (badDomainImport) {
          domainViolations.add(path);
        }
        continue;
      }

      if (path.contains('/presentation/')) {
        if (imports.any((String target) => target.contains('/data/'))) {
          presentationViolations.add(path);
        }
        continue;
      }

      final bool canWireData =
          path.startsWith('lib/app/providers/') ||
          path.startsWith('lib/dev/') ||
          path.contains('/data/');
      if (!canWireData &&
          imports.any((String target) => target.contains('/data/'))) {
        nonWiringDataViolations.add(path);
      }
    }

    _assertViolationsMatchAllowlist(
      ruleName: 'Domain purity',
      actual: domainViolations,
      allowlist: _allowedDomainUiImports,
    );
    _assertViolationsMatchAllowlist(
      ruleName: 'Presentation -> data isolation',
      actual: presentationViolations,
      allowlist: _allowedPresentationDataImports,
    );
    _assertViolationsMatchAllowlist(
      ruleName: 'Data wiring isolation (composition root & dev only)',
      actual: nonWiringDataViolations,
      allowlist: _allowedApplicationDataImports,
    );
    _assertViolationsMatchAllowlist(
      ruleName: 'Database data repository allowlist',
      actual: actualDatabaseDataFiles,
      allowlist: _allowedDatabaseDataFiles,
    );
    expect(
      dbBoundaryViolations,
      isEmpty,
      reason: 'Database layer violations:\n${dbBoundaryViolations.join('\n')}',
    );
    expect(
      storageBoundaryViolations,
      isEmpty,
      reason:
          'Storage & Vault boundary violations:\n${storageBoundaryViolations.join('\n')}',
    );
  });

  test('scan engine: one door to OpenCV, no camera, no private data in logs', () {
    const String engine = 'lib/core/scan_engine/';
    final RegExp import = RegExp(
      r"""^(?:import|export)\s+['"]([^'"]+)['"]""",
      multiLine: true,
    );
    final List<String> wrong = <String>[];
    for (final File file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))) {
      final String path = file.path.replaceAll(r'\', '/');
      final String text = file.readAsStringSync();
      for (final RegExpMatch m in import.allMatches(text)) {
        final String target = m.group(1)!;
        if (target.startsWith('package:dartcv4/') &&
            !path.startsWith('${engine}data/')) {
          wrong.add('$path uses OpenCV outside the engine');
        }
        if (path.startsWith(engine) &&
            (target.contains('camera') || target.contains('/features/'))) {
          wrong.add('$path knows about $target');
        }
        if (path.startsWith('${engine}domain/') &&
            (target.startsWith('package:flutter') || target == 'dart:ui')) {
          wrong.add('$path is not plain Dart: $target');
        }
      }
      if (path.startsWith(engine) &&
          RegExp(r'AppLogger|debugPrint\(|[^\w.]print\(').hasMatch(text)) {
        wrong.add('$path writes to the log');
      }
    }
    expect(wrong, isEmpty);

    // The router keeps Scan Lab out of release code with a constant.
    final String router = File(
      'lib/app/app_router.dart',
    ).readAsStringSync().replaceAll('\r\n', '\n');
    expect('ScanLabScreen('.allMatches(router).length, 1);
    expect(router, contains('!kReleaseMode && allowDebugStates\n            ? const ScanLabScreen()'));
  });
}
