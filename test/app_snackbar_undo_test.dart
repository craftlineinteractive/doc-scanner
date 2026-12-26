import 'package:docscanner/core/constants/app_durations.dart';
import 'package:docscanner/core/widgets/feedback/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(
  WidgetTester tester, {
  required VoidCallback onUndo,
  bool screenReader = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          accessibleNavigation: screenReader,
        ),
        child: ScaffoldMessenger(child: child!),
      ),
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => showAppSnackbar(
              context: context,
              message: 'Deleted',
              onUndo: onUndo,
            ),
            child: const Text('Delete'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Delete'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Undo message works for its full time, then closes', (
    WidgetTester tester,
  ) async {
    int undone = 0;
    await _show(tester, onUndo: () => undone++);

    await tester.pump(
      AppDurations.snackbarDuration - const Duration(milliseconds: 200),
    );
    expect(find.text('Deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, 1);

    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(AppDurations.snackbarDuration);
    await tester.pumpAndSettle();
    expect(find.text('Deleted'), findsNothing);
    expect(undone, 1);
  });

  testWidgets('Undo message stays open for screen reader users', (
    WidgetTester tester,
  ) async {
    await _show(tester, onUndo: () {}, screenReader: true);
    await tester.pump(AppDurations.snackbarDuration * 3);
    await tester.pumpAndSettle();
    expect(find.text('Deleted'), findsOneWidget);
  });
}
