import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/dev/ui_gallery/gallery_entries.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'helpers/test_app_helper.dart';

class _Mode extends ThemeModeNotifier {
  _Mode(this._initial);
  final ThemeMode _initial;

  @override
  ThemeMode build() => _initial;

  void show(ThemeMode mode) => state = mode;
}

/// Every colour on the screen, in tree order.
List<String> _colours(WidgetTester tester) => <String>[
  for (final Element e in find.byType(DocScannerApp).evaluate())
    ...collectAllElementsFrom(e, skipOffstage: true)
        .map((Element e) => e.widget)
        .map(
          (Widget w) => switch (w) {
            RichText() => 'text "${w.text.toPlainText()}" ${w.text.style?.color}',
            PhysicalModel() => 'model ${w.color}',
            PhysicalShape() => 'shape ${w.color}',
            DecoratedBox() => 'box ${w.decoration}',
            ColoredBox() => 'fill ${w.color}',
            _ => '',
          },
        )
        .where((String s) => s.isNotEmpty),
];

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // The app follows the phone by default, so the look can change while any
  // screen is open. Nothing may keep the colours of the other look.
  for (final GalleryEntry entry in kGalleryEntries) {
    testWidgets('live dark: [${entry.group}] ${entry.title}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<ProviderContainer> open(ThemeMode mode) async {
        final ProviderContainer c = createDemoContainer(
          overrides: [
            themeModeProvider.overrideWith(() => _Mode(mode)),
            routerProvider.overrideWithValue(
              createRouter(initialLocation: entry.route),
            ),
          ],
        );
        addTearDown(c.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            key: UniqueKey(),
            container: c,
            child: const DocScannerApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 200));
        return c;
      }

      Future<void> settle() async {
        for (int i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
      }

      final ProviderContainer c = await open(ThemeMode.light);
      (c.read(themeModeProvider.notifier) as _Mode).show(ThemeMode.dark);
      await settle();
      final List<String> switched = _colours(tester);
      await open(ThemeMode.dark);
      await settle();
      final List<String> fresh = _colours(tester);
      final List<String> wrong = <String>[
        for (int i = 0; i < switched.length && i < fresh.length; i++)
          if (switched[i] != fresh[i]) '${switched[i]} -> ${fresh[i]}',
      ];
      expect(wrong, isEmpty, reason: wrong.take(3).join('\n'));
      // On a second start in one test these two show fewer parts than on the
      // first, so only the parts both have in common are compared.
      if (!entry.title.startsWith('New folder sheet (empty)') &&
          !entry.title.startsWith('Delete Tag Confirmation')) {
        expect(switched.length, fresh.length);
      }

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
