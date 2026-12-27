import 'dart:convert';

import '../../../core/models/page_edits.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../domain/crop_quad.dart';
import '../domain/crop_shape.dart';
import '../domain/page_photo.dart';
import '../domain/scan_filter.dart';
import '../domain/scan_page.dart';
import '../domain/scan_session_state.dart';

/// The list of pages as it is written beside the photos.
///
/// Holds no paths: a photo is found by the name of its file. Anything that
/// cannot be read falls back to the untouched photo, so a damaged list never
/// costs a page.
abstract final class ScanDraftCodec {
  static String encode(ScanSessionState s, Set<String> removed) =>
      jsonEncode(<String, Object?>{
        'version': 1,
        'name': s.docName,
        'named': s.isNamed,
        'current': s.currentIndex,
        'folder': s.folderId,
        'addTo': s.addTo,
        'savingAs': s.savingAs,
        'removed': removed.toList(),
        'pages': <Object?>[
          for (final ScanPage p in s.pages)
            if (p.photo != null) _page(p),
        ],
      });

  static Map<String, Object?> _page(ScanPage p) => <String, Object?>{
    'id': p.id,
    'filter': p.filter.key,
    'strength': p.filterStrength,
    'turns': p.rotationQuarterTurns,
    'flipped': p.isFlipped,
    'shape': p.shape.name,
    'corners': p.edits.cornersText,
    'degrees': p.photo!.degrees,
    'focal': p.photo!.focal,
  };

  /// Puts the photos in [files] (id to path, oldest first) back in order.
  static ScanSessionState decode(String? text, Map<String, String> files) {
    Map<String, Object?> top = const <String, Object?>{};
    try {
      if (text != null) top = (jsonDecode(text) as Map).cast<String, Object?>();
    } on Object {
      // Not readable: the photos alone are enough.
    }
    final Set<String> removed = <String>{
      for (final Object? id in _list(top['removed'])) '$id',
    };
    final Map<String, String> left = <String, String>{
      for (final MapEntry<String, String> f in files.entries)
        if (!removed.contains(f.key)) f.key: f.value,
    };
    final List<ScanPage> pages = <ScanPage>[];
    for (final Object? raw in _list(top['pages'])) {
      if (raw is! Map) continue;
      final Map<Object?, Object?> m = raw;
      final String? path = left.remove('${m['id']}');
      if (path != null) pages.add(_read('${m['id']}', path, m));
    }
    // Taken just before the app stopped, and not in the list yet. They get the
    // filter of the page before.
    final String? filter = pages.isEmpty ? null : pages.last.filter.key;
    for (final MapEntry<String, String> f in left.entries) {
      pages.add(_read(f.key, f.value, <Object?, Object?>{'filter': filter}));
    }
    final Object? current = top['current'], name = top['name'];
    return ScanSessionState(
      pages: pages,
      currentIndex: pages.isEmpty
          ? 0
          : (current is int ? current : 0).clamp(0, pages.length - 1),
      docName: name is String && name.trim().isNotEmpty
          ? name
          : const ScanSessionState().docName,
      isNamed: top['named'] == true,
      folderId: _id(top['folder']),
      addTo: _id(top['addTo']),
      savingAs: _id(top['savingAs']),
    );
  }

  static String? _id(Object? v) => v is String && v.isNotEmpty ? v : null;

  static List<Object?> _list(Object? v) => v is List ? v : const <Object?>[];

  static ScanPage _read(String id, String path, Map<Object?, Object?> m) {
    double? number(String key) {
      final Object? v = m[key];
      return v is num && v.isFinite ? v.toDouble() : null;
    }

    final Object? turns = m['turns'], corners = m['corners'];
    return ScanPage(
      id: id,
      variant: MockDocumentVariant.invoice,
      crop: const CropQuad.standard(),
      filter: ScanFilter.values.firstWhere(
        (ScanFilter f) => f.key == m['filter'],
        orElse: () => ScanFilter.original,
      ),
      filterStrength: (number('strength') ?? 1).clamp(0, 1).toDouble(),
      rotationQuarterTurns: turns is int ? turns % 4 : 0,
      isFlipped: m['flipped'] == true,
      shape: CropShape.values.firstWhere(
        (CropShape s) => s.name == m['shape'],
        orElse: () => CropShape.free,
      ),
      photo: PagePhoto(
        path: path,
        corners: PageEdits.parseCorners(corners is String ? corners : null),
        degrees: number('degrees'),
        focal: number('focal'),
      ),
    );
  }
}
