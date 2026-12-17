import 'dart:async';
import 'support/font_test_helper.dart';

/// Global test harness executed before every test file under `test/`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  enableAhemFontForTests();
  await testMain();
}
