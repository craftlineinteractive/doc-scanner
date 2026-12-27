import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/storage/free_space_source.dart';
import '../../../core/utils/storage_check.dart';
import '../domain/scan_draft.dart';
import '../domain/scan_page.dart';
import '../domain/scan_session_state.dart';
import 'scan_draft_codec.dart';

/// Room kept free for one photo of a very good camera.
const int kDraftPhotoReserve = 30 * 1024 * 1024;

/// Keeps the unfinished scan in the app's private folder `draft/`.
///
/// Every photo is its own file, written under another name first and renamed
/// when it is complete and flushed. The list beside them only adds order and
/// settings, so a lost list never costs a photo.
class FileScanDraftStore implements ScanDraftStore {
  FileScanDraftStore(
    this._supportDir, {
    this._freeSpace = const UnknownFreeSpace(),
  });

  final Future<Directory> Function() _supportDir;
  final FreeSpaceSource _freeSpace;

  static const String _folder = 'draft';
  static const String _listName = 'pages.json';
  static final RegExp _photoName = RegExp(r'^([0-9a-f]{32})\.(jpg|png|webp)$');

  /// Every page this run has seen, so that removed ones can be told from
  /// photos that never reached the list.
  final Set<String> _known = <String>{};
  ScanSessionState? _waiting;
  Future<void>? _writing;
  int _round = 0;

  Future<Directory> _dir() async =>
      Directory(p.join((await _supportDir()).path, _folder));

  Future<File> _unfinished(String id) async =>
      File(p.join((await _dir()).path, '$id.part'));

  @override
  Future<String> newPhotoPath(String id) => _guard(() async {
    int? free;
    try {
      free = await _freeSpace.freeBytes();
    } on Object {
      free = null;
    }
    if (free != null && !hasEnoughSpaceBytes(kDraftPhotoReserve, free)) {
      throw const AppException(AppFailure.storageFull());
    }
    final File file = await _unfinished(id);
    await file.parent.create(recursive: true);
    return file.path;
  });

  @override
  Future<String> keep(String id, {String extension = 'jpg'}) =>
      _guard(() async {
        final File part = await _unfinished(id);
        if (!await part.exists() || await part.length() == 0) {
          throw const AppException(AppFailure.storageUnavailable());
        }
        final RandomAccessFile raf = await part.open(mode: FileMode.append);
        try {
          await raf.flush();
        } finally {
          await raf.close();
        }
        final String path = p.join(part.parent.path, '$id.$extension');
        await part.rename(path);
        _known.add(id);
        return path;
      });

  @override
  Future<void> dropUnfinished(String id) async {
    try {
      final File part = await _unfinished(id);
      if (await part.exists()) await part.delete();
    } on FileSystemException {
      // Cleared with the draft later.
    }
  }

  @override
  void remember(ScanSessionState session) {
    _waiting = session;
    _writing ??= _write().whenComplete(() {
      _writing = null;
      final ScanSessionState? late = _waiting;
      if (late != null) remember(late);
    });
  }

  Future<void> _write() async {
    // Several changes in one moment become one file.
    await Future<void>.delayed(Duration.zero);
    while (_waiting != null) {
      final ScanSessionState next = _waiting!;
      final int round = _round;
      _waiting = null;
      final Set<String> pages = <String>{
        for (final ScanPage page in next.pages) page.id,
      };
      _known.addAll(pages);
      try {
        final Directory dir = await _dir();
        if (!await dir.exists()) {
          if (next.pages.every((ScanPage page) => page.photo == null)) continue;
          await dir.create(recursive: true);
        }
        final File staged = File(p.join(dir.path, '$_listName.new'));
        await staged.writeAsString(
          ScanDraftCodec.encode(next, _known.difference(pages)),
          flush: true,
        );
        if (round != _round) {
          await staged.delete();
          continue;
        }
        await staged.rename(p.join(dir.path, _listName));
      } on FileSystemException {
        // The photos are safe; only order and settings are older.
        AppLogger.instance.w('Scan draft list could not be written');
      }
    }
  }

  @override
  Future<void> settled() async {
    while (_writing != null) {
      await _writing;
    }
  }

  @override
  Future<ScanSessionState?> load() async {
    await settled();
    try {
      final Directory dir = await _dir();
      await _clearOld(dir.parent);
      if (!await dir.exists()) return null;
      final List<(DateTime, String, String)> photos =
          <(DateTime, String, String)>[];
      await for (final FileSystemEntity e in dir.list(followLinks: false)) {
        if (e is! File) continue;
        final String name = p.basename(e.path);
        final RegExpMatch? m = _photoName.firstMatch(name);
        try {
          if (name.endsWith('.part') && await _isWholeJpeg(e)) {
            // The app was stopped while another camera app was open, or just
            // before the photo got its name.
            final String id = name.substring(0, name.length - 5);
            final File whole = await e.rename(p.join(dir.path, '$id.jpg'));
            photos.add(((await whole.stat()).modified, id, whole.path));
          } else if (m != null) {
            final FileStat stat = await e.stat();
            if (stat.size > 0) photos.add((stat.modified, m[1]!, e.path));
          } else if (name.endsWith('.part') || name.endsWith('.new')) {
            await e.delete();
          }
        } on FileSystemException {
          // One file in the way must not hide the others.
        }
      }
      photos.sort((a, b) => a.$1.compareTo(b.$1));
      final File list = File(p.join(dir.path, _listName));
      String? text;
      if (await list.exists()) {
        try {
          text = await list.readAsString();
        } on Object {
          text = null;
        }
      }
      final ScanSessionState found = ScanDraftCodec.decode(
        text,
        <String, String>{
          for (final (_, String id, String path) in photos) id: path,
        },
      );
      if (found.pages.isEmpty) {
        await discard();
        return null;
      }
      _known.addAll(photos.map(((DateTime, String, String) f) => f.$2));
      return found;
    } on FileSystemException {
      AppLogger.instance.w('Scan draft could not be read');
      return null;
    }
  }

  @override
  Future<void> discard() async {
    _round++;
    _waiting = null;
    await settled();
    _known.clear();
    try {
      final Directory dir = await _dir();
      if (!await dir.exists()) return;
      // Renamed first: a draft is either all there or gone.
      final Directory old = await dir.rename(
        p.join(
          dir.parent.path,
          '${_folder}_old_${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      await old.delete(recursive: true);
    } on FileSystemException {
      AppLogger.instance.w('Scan draft could not be cleared at once');
    }
  }

  static final RegExp _partName = RegExp(r'^[0-9a-f]{32}\.part$');

  static Future<bool> _isWholeJpeg(File file) async {
    if (!_partName.hasMatch(p.basename(file.path))) return false;
    final int size = await file.length();
    if (size < 1000) return false;
    final RandomAccessFile raf = await file.open();
    try {
      final List<int> start = await raf.read(2);
      await raf.setPosition(size - 2);
      final List<int> end = await raf.read(2);
      return start[0] == 0xFF && start[1] == 0xD8 &&
          end[0] == 0xFF && end[1] == 0xD9;
    } finally {
      await raf.close();
    }
  }

  Future<void> _clearOld(Directory parent) async {
    if (!await parent.exists()) return;
    await for (final FileSystemEntity e in parent.list(followLinks: false)) {
      if (e is Directory && p.basename(e.path).startsWith('${_folder}_old_')) {
        try {
          await e.delete(recursive: true);
        } on FileSystemException {
          // Tried again at the next start.
        }
      }
    }
  }

  Future<T> _guard<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on FileSystemException catch (e, s) {
      throw AppException(failureFromError(e, s));
    }
  }
}
