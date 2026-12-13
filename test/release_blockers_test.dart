// Run with:
//   flutter test --dart-define=RELEASE_CHECK=true test/release_blockers_test.dart
import 'package:docscanner/core/constants/app_config.dart';
import 'package:docscanner/features/legal/domain/legal_document.dart';
import 'package:flutter_test/flutter_test.dart';

const bool _kRunReleaseCheck = bool.fromEnvironment('RELEASE_CHECK');

void main() {
  group(
    'Release blockers verification',
    () {
      test('AppConfig supportEmail is not an example.com placeholder', () {
        expect(AppConfig.supportEmail.contains('example.com'), isFalse);
      });

      test('AppConfig URLs are not example.com placeholders', () {
        expect(AppConfig.websiteUrl.contains('example.com'), isFalse);
        expect(AppConfig.privacyPolicyUrl.contains('example.com'), isFalse);
        expect(AppConfig.termsUrl.contains('example.com'), isFalse);
      });

      test('AppConfig developerName placeholder flag is cleared', () {
        expect(AppConfig.developerNameIsPlaceholder, isFalse);
      });

      test('Legal drafts are finalised and lawyer-reviewed', () {
        expect(kLegalTextIsFinal, isTrue);
      });
    },
    skip: !_kRunReleaseCheck
        ? 'Skipped unless --dart-define=RELEASE_CHECK=true is passed.'
        : false,
  );
}
