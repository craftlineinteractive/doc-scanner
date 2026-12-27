import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the UI v3 rules in `docs/design_specs/UI_V3_ios_redesign.md`:
/// no gradients, no blur, no coloured shadows, no decorative borders and no
/// indigo or violet from the previous palette.

/// Files that may draw a border, each because the line carries meaning.
const Map<String, String> kBorderAllowlist = <String, String>{
  'core/theme/app_theme.dart': 'BorderSide.none only',
  'core/widgets/buttons/shutter_button.dart': 'camera shutter ring',
  'core/widgets/camera/crop_magnifier.dart': 'crop loupe edge',
  'core/widgets/mock/mock_camera_background.dart': 'sample camera scene',
  'core/widgets/mock/mock_document_page.dart': 'document page edge',
  'features/annotation/presentation/dialogs/text_annotation_dialog.dart':
      'selected colour swatch',
  'features/annotation/presentation/widgets/annotation_context_bar.dart':
      'selected colour swatch',
  'features/annotation/presentation/widgets/annotation_selection_overlay.dart':
      'selection handles',
  'features/camera/presentation/widgets/camera_viewfinder.dart':
      'camera guides',
  'features/camera/presentation/widgets/spirit_level_widget.dart':
      'camera level guide',
  'features/document_viewer/presentation/widgets/post_scan_canvas.dart':
      'text selection on the page',
  'features/folders/presentation/widgets/folder_style_pickers.dart':
      'selected colour swatch',
  'features/onboarding/presentation/widgets/illustrations/permissions_header_illustration.dart':
      'cut-out ring between overlapping badges',
  'features/search/presentation/widgets/search_empty_illustration.dart':
      'cut-out ring between overlapping badges',
  'features/signature/presentation/widgets/sign_placement_overlay.dart':
      'placement handles',
  'features/signature/presentation/widgets/signature_pad_controls.dart':
      'selected ink swatch',
  'features/tags/presentation/sheets/tag_editor_sheet.dart':
      'selected colour swatch',
  'features/themes/presentation/widgets/theme_preset_card.dart':
      'selected accent swatch',
  'features/watermark/presentation/widgets/watermark_controls_card.dart':
      'selected colour swatch',
};

/// Files that may declare a shadow. Every shadow must be neutral black.
const Set<String> kShadowAllowlist = <String>{
  'core/theme/app_shadows.dart',
  'core/widgets/mock/mock_document_page.dart',
};

/// Indigo and violet values of the previous palette.
const List<String> kRetiredColours = <String>[
  '4F46E5', '4338CA', '3730A3', '6366F1', '818CF8', 'A5B4FC', 'C7D2FE', //
  'E0E7FF', 'EEF2FF', '7C3AED', '6D28D9', '5B21B6', '8B5CF6', 'A78BFA', //
  'EDE9FE', 'F5F3FF', '232645', '271E45',
];

final RegExp _gradient = RegExp(
  r'\b(?:Linear|Radial|Sweep)Gradient\(|\bGradient\.(?:linear|radial|sweep)|\bShaderMask\(',
);
final RegExp _blur = RegExp(
  r'\bBackdropFilter\b|ImageFilter\.blur|\bMaskFilter\b',
);
final RegExp _border = RegExp(
  r'Border\.all\(|BorderSide\(|\bOutlineInputBorder\(|\bBorder\(|(?<!\w)(?:Vertical)?Divider\(',
);
final RegExp _shadowColour = RegExp(r'BoxShadow\(\s*color:\s*([^\n]+)');
final RegExp _neutralBlack = RegExp(
  r'Color\(0x[0-2][0-9A-Fa-f]000000\)|Color\.fromRGBO\(0, 0, 0, 0\.(?:0\d|1[0-8]?)\)',
);

String _withoutComments(String source) => source
    .split('\n')
    .map((String l) => l.trimLeft().startsWith('//') ? '' : l)
    .join('\n');

Map<String, String> _sources() {
  final Map<String, String> out = <String, String>{};
  for (final FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    final String path = e.path.replaceAll(r'\', '/').replaceFirst('lib/', '');
    if (path.startsWith('dev/') || path.endsWith('.g.dart')) continue;
    out[path] = _withoutComments(e.readAsStringSync());
  }
  return out;
}

List<String> _hits(Map<String, String> files, RegExp pattern) => <String>[
  for (final MapEntry<String, String> f in files.entries)
    for (final RegExpMatch m in pattern.allMatches(f.value))
      '${f.key}:${'\n'.allMatches(f.value.substring(0, m.start)).length + 1} ${m[0]}',
];

void main() {
  final Map<String, String> files = _sources();

  test('scans the real source tree', () {
    expect(files.length, greaterThan(300));
    expect(files.keys, contains('core/theme/app_theme.dart'));
  });

  test('no gradients, but for the palette that is one', () {
    final Map<String, String> others = <String, String>{...files}
      ..remove('features/folders/presentation/dialogs/own_color_dialog.dart');
    expect(_hits(others, _gradient), isEmpty);
  });

  test('no blur or glow filters', () => expect(_hits(files, _blur), isEmpty));

  test('shadows are neutral black and live in the allowed files', () {
    final List<String> bad = <String>[];
    for (final MapEntry<String, String> f in files.entries) {
      for (final RegExpMatch m in _shadowColour.allMatches(f.value)) {
        if (!kShadowAllowlist.contains(f.key) ||
            !_neutralBlack.hasMatch(m[1]!)) {
          bad.add('${f.key} ${m[1]}');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('borders only where they carry meaning', () {
    final List<String> bad = _hits(files, _border)
        .where((String h) => !kBorderAllowlist.containsKey(h.split(':').first))
        .toList();
    expect(bad, isEmpty, reason: 'Separate with fill and spacing instead.');
  });

  test('border allowlist has no stale entries', () {
    final Set<String> used = _hits(
      files,
      RegExp('${_border.pattern}|BorderSide\\.none'),
    ).map((String h) => h.split(':').first).toSet();
    expect(kBorderAllowlist.keys.toSet().difference(used), isEmpty);
  });

  test('no indigo or violet from the previous palette', () {
    final RegExp retired = RegExp(
      '0x[0-9A-F]{2}(?:${kRetiredColours.join('|')})',
      caseSensitive: false,
    );
    expect(_hits(files, retired), isEmpty);
  });

  test('the patterns catch what they are meant to catch', () {
    expect(_gradient.hasMatch('LinearGradient(colors: x)'), isTrue);
    expect(_blur.hasMatch('BackdropFilter(filter: f)'), isTrue);
    expect(_border.hasMatch('const Divider(height: 1)'), isTrue);
    expect(_border.hasMatch('side: BorderSide(color: c)'), isTrue);
    expect(_border.hasMatch('const StadiumBorder()'), isFalse);
    expect(_neutralBlack.hasMatch('Color(0x2E000000),'), isTrue);
    expect(_neutralBlack.hasMatch('Color(0x2E4F46E5),'), isFalse);
  });
}
