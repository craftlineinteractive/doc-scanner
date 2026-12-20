import 'package:path/path.dart' as p;

import 'path_validator.dart';

/// Top-level subdirectory name inside application support directory.
const String kVaultFolderName = 'vault';

/// Layout marker filename stored directly inside `vault/`.
const String kVaultMarkerFileName = '.vault-v1';

/// Expected text content written inside [kVaultMarkerFileName].
const String kVaultLayoutVersionText = '1';

const String kVaultDocsDir = 'docs';
const String kVaultThumbsDir = 'thumbs';
const String kVaultTmpDir = 'tmp';
const String kVaultExportsDir = 'exports';
const String kVaultBackupsDir = 'backups';

/// Image extensions accepted for vault document pages.
const Set<String> kAllowedPageExtensions = <String>{'jpg', 'png', 'webp'};

/// Kind of vault path recognized by [VaultLayout.parse].
enum VaultPathKind {
  marker,
  pageOriginal,
  pageProcessed,
  pageThumb,
  documentDir,
  exportFile,
  backupFile,
  tempFile,
}

/// Parsed representation of a valid relative path inside `vault/`.
class VaultPath {
  const VaultPath({
    required this.kind,
    required this.relPath,
    this.docId,
    this.pageId,
    this.ext,
  });

  final VaultPathKind kind;
  final String relPath;
  final String? docId;
  final String? pageId;
  final String? ext;

  bool get isPageFile =>
      kind == VaultPathKind.pageOriginal ||
      kind == VaultPathKind.pageProcessed ||
      kind == VaultPathKind.pageThumb;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is VaultPath &&
            other.kind == kind &&
            other.relPath == relPath &&
            other.docId == docId &&
            other.pageId == pageId &&
            other.ext == ext);
  }

  @override
  int get hashCode => Object.hash(kind, relPath, docId, pageId, ext);
}

final RegExp _hexIdPattern = RegExp(r'^[0-9a-f]{32}$');
final RegExp _docPageFilePattern = RegExp(
  r'^([0-9a-f]{32})_(orig|proc)\.(jpg|png|webp)$',
);
final RegExp _thumbFilePattern = RegExp(r'^([0-9a-f]{32})\.jpg$');
final RegExp _tmpFilePattern = RegExp(r'^([0-9a-f]{16,64})\.part$');
final RegExp _safeArchiveFilePattern = RegExp(r'^[A-Za-z0-9._-]+$');

/// Pure POSIX layout builder & parser for all relative paths under `vault/`.
///
/// Always uses POSIX forward slashes regardless of host platform.
class VaultLayout {
  const VaultLayout._();

  static final p.Context _posix = p.posix;

  /// Relative path to the layout marker file (`.vault-v1`).
  static const String markerPath = kVaultMarkerFileName;

  /// Validates that [id] is a 32-character lowercase hexadecimal identifier.
  static bool isValidHexId(String id) => _hexIdPattern.hasMatch(id);

  /// Relative path for a page's original image under `docs/`.
  static String pageOriginal(
    String docId,
    String pageId, [
    String ext = 'jpg',
  ]) {
    _assertHexId(docId, 'docId');
    _assertHexId(pageId, 'pageId');
    _assertPageExt(ext);
    return _posix.join(kVaultDocsDir, docId, '${pageId}_orig.$ext');
  }

  /// Relative path for a page's processed image under `docs/`.
  static String pageProcessed(
    String docId,
    String pageId, [
    String ext = 'jpg',
  ]) {
    _assertHexId(docId, 'docId');
    _assertHexId(pageId, 'pageId');
    _assertPageExt(ext);
    return _posix.join(kVaultDocsDir, docId, '${pageId}_proc.$ext');
  }

  /// Relative path for a page's thumbnail (`.jpg` only) under `thumbs/`.
  static String pageThumb(String docId, String pageId) {
    _assertHexId(docId, 'docId');
    _assertHexId(pageId, 'pageId');
    return _posix.join(kVaultThumbsDir, docId, '$pageId.jpg');
  }

  /// Relative directory path for all original/processed pages of [docId].
  static String documentDir(String docId) {
    _assertHexId(docId, 'docId');
    return _posix.join(kVaultDocsDir, docId);
  }

  /// Relative directory path for thumbnails of [docId].
  static String documentThumbDir(String docId) {
    _assertHexId(docId, 'docId');
    return _posix.join(kVaultThumbsDir, docId);
  }

  /// Relative path for an atomic staging file under `tmp/`.
  static String tempPath(String randomHex) {
    if (!RegExp(r'^[0-9a-f]{16,64}$').hasMatch(randomHex)) {
      throw ArgumentError.value(
        randomHex,
        'randomHex',
        'Must be 16 to 64 lowercase hex characters',
      );
    }
    return _posix.join(kVaultTmpDir, '$randomHex.part');
  }

  /// Relative path for a staged export under `exports/`.
  static String exportPath(String fileName) {
    _assertArchiveFile(fileName);
    return _posix.join(kVaultExportsDir, fileName);
  }

  /// Relative path for a local backup bundle under `backups/`.
  static String backupPath(String fileName) {
    _assertArchiveFile(fileName);
    return _posix.join(kVaultBackupsDir, fileName);
  }

  /// Parses [relPath] strictly against the v1 vault layout. Returns `null` for
  /// invalid, hostile, or non-matching paths.
  static VaultPath? parse(String relPath) {
    final PathValidationResult validation = validateRelPath(relPath);
    if (!validation.isValid) return null;

    final List<String> segments = _posix.split(relPath);
    if (_posix.joinAll(segments) != relPath) return null;

    if (segments.length == 1 && segments.single == kVaultMarkerFileName) {
      return VaultPath(kind: VaultPathKind.marker, relPath: relPath);
    }

    if (segments.length == 2) {
      final String area = segments[0];
      final String second = segments[1];
      if (area == kVaultDocsDir && isValidHexId(second)) {
        return VaultPath(
          kind: VaultPathKind.documentDir,
          relPath: relPath,
          docId: second,
        );
      }
      if (area == kVaultTmpDir) {
        final RegExpMatch? m = _tmpFilePattern.firstMatch(second);
        if (m != null) {
          return VaultPath(
            kind: VaultPathKind.tempFile,
            relPath: relPath,
            ext: 'part',
          );
        }
      }
      if (area == kVaultExportsDir && _isValidArchiveFilename(second)) {
        return VaultPath(
          kind: VaultPathKind.exportFile,
          relPath: relPath,
          ext: _posix.extension(second).replaceFirst('.', ''),
        );
      }
      if (area == kVaultBackupsDir && _isValidArchiveFilename(second)) {
        return VaultPath(
          kind: VaultPathKind.backupFile,
          relPath: relPath,
          ext: _posix.extension(second).replaceFirst('.', ''),
        );
      }
      return null;
    }

    if (segments.length == 3) {
      final String area = segments[0];
      final String docId = segments[1];
      final String file = segments[2];
      if (!isValidHexId(docId)) return null;

      if (area == kVaultDocsDir) {
        final RegExpMatch? m = _docPageFilePattern.firstMatch(file);
        if (m == null) return null;
        final String pageId = m.group(1)!;
        final String variant = m.group(2)!;
        final String ext = m.group(3)!;
        return VaultPath(
          kind: variant == 'orig'
              ? VaultPathKind.pageOriginal
              : VaultPathKind.pageProcessed,
          relPath: relPath,
          docId: docId,
          pageId: pageId,
          ext: ext,
        );
      }

      if (area == kVaultThumbsDir) {
        final RegExpMatch? m = _thumbFilePattern.firstMatch(file);
        if (m == null) return null;
        return VaultPath(
          kind: VaultPathKind.pageThumb,
          relPath: relPath,
          docId: docId,
          pageId: m.group(1)!,
          ext: 'jpg',
        );
      }
    }

    return null;
  }

  static void _assertHexId(String id, String name) {
    if (!isValidHexId(id)) {
      throw ArgumentError.value(id, name, 'Expected 32 lowercase hex chars');
    }
  }

  static void _assertPageExt(String ext) {
    if (!kAllowedPageExtensions.contains(ext)) {
      throw ArgumentError.value(ext, 'ext', 'Allowed: jpg, png, webp');
    }
  }

  static bool _isValidArchiveFilename(String name) {
    return _safeArchiveFilePattern.hasMatch(name) &&
        !name.startsWith('.') &&
        !name.endsWith('.');
  }

  static void _assertArchiveFile(String fileName) {
    if (!_isValidArchiveFilename(fileName) ||
        fileName.length > kMaxVaultSegmentLength) {
      throw ArgumentError.value(fileName, 'fileName', 'Invalid archive name');
    }
  }
}
