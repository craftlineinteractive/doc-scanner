import 'package:docscanner/core/constants/app_config.dart';
import 'package:docscanner/features/account/domain/account_rules.dart';
import 'package:docscanner/features/help/data/faq_content.dart';
import 'package:docscanner/features/help/domain/faq.dart';
import 'package:docscanner/features/storage/domain/storage_usage.dart';
import 'package:docscanner/features/support/domain/feedback_rules.dart';
import 'package:docscanner/features/support/domain/rating_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('M19 Pure Domain Tests', () {
    test('searchFaq handles tokens, question priority, category, and 101-char cap', () {
      expect(searchFaq(kFaqItems, '').length, kFaqItems.length);

      const List<FaqItem> custom = <FaqItem>[
        FaqItem(
          id: 'a',
          category: FaqCategory.backupPrivacy,
          question: 'How do restores work?',
          answer: 'Use Google Drive backup.',
        ),
        FaqItem(
          id: 'b',
          category: FaqCategory.backupPrivacy,
          question: 'How does Drive backup work?',
          answer: 'Files stay private.',
        ),
      ];
      final List<FaqItem> ordered = searchFaq(custom, 'BACKUP');
      expect(ordered.map((e) => e.id).toList(), <String>['b', 'a']);

      final List<FaqItem> andMatched = searchFaq(custom, 'drive backup');
      expect(andMatched.length, 2);

      final List<FaqItem> filtered = searchFaq(
        kFaqItems,
        '',
        category: FaqCategory.security,
      );
      expect(
        filtered.every((FaqItem i) => i.category == FaqCategory.security),
        isTrue,
      );

      final String q101 = '${'a' * 100}z';
      expect(searchFaq(kFaqItems, q101), isEmpty);
    });

    test('validateFeedbackMessage checks bounds and strips control chars', () {
      expect(validateFeedbackMessage('123456789').isValid, isFalse);
      expect(validateFeedbackMessage('1234567890').isValid, isTrue);
      expect(validateFeedbackMessage('a' * 1500).isValid, isTrue);
      expect(validateFeedbackMessage('a' * 1501).isValid, isFalse);
      final cleaned = validateFeedbackMessage('Hello\x00 world\x07!');
      expect(cleaned.isValid, isTrue);
      expect(cleaned.cleanedText, 'Hello world!');
    });

    test('buildDiagnosticsLines returns 5 lines with zero forbidden words', () {
      const DiagnosticsInfo info = DiagnosticsInfo(
        appVersion: '1.0.0',
        build: '1',
        androidVersion: '16',
        deviceModel: 'Pixel 6 Pro',
        languageCode: 'en',
      );
      final List<String> lines = buildDiagnosticsLines(info);
      expect(lines.length, 5);
      final String combined = lines.join(' ').toLowerCase();
      for (final String word in kDiagnosticsForbiddenWords) {
        expect(combined.contains(word), isFalse);
      }
    });

    test('buildFeedbackMailto percent-encodes safely and caps encoded body < 1900', () {
      final Uri uri = buildFeedbackMailto(
        to: AppConfig.supportEmail,
        type: FeedbackType.problem,
        message: 'Issue with & ? # and spaces',
        contactEmail: 'user@example.org',
        diagnosticsLines: <String>['App version: 1.0.0'],
      );
      final String raw = uri.toString();
      expect(raw.contains('+'), isFalse);
      expect(raw.contains('%20'), isTrue);
      expect(raw.contains('%26'), isTrue);
      expect(raw.contains('%3F'), isTrue);
      expect(raw.contains('%23'), isTrue);

      final String nonAscii1500 = 'अ' * 1500;
      final Uri worstCase = buildFeedbackMailto(
        to: AppConfig.supportEmail,
        type: FeedbackType.other,
        message: nonAscii1500,
        contactEmail: 'user@example.org',
        diagnosticsLines: buildDiagnosticsLines(
          const DiagnosticsInfo(
            appVersion: '1.0.0',
            build: '1',
            androidVersion: '16',
            deviceModel: 'Pixel 6 Pro',
            languageCode: 'en',
          ),
        ),
      );
      final String encodedBody = worstCase.query.split('body=').last;
      expect(encodedBody.length, lessThan(1900));
    });

    test('shouldPromptForRating and buildShareText enforce all conditions', () {
      expect(
        shouldPromptForRating(
          scanCount: 5,
          daysSinceInstall: 3,
          lastPromptDaysAgo: null,
          promptCount: 0,
          hasRated: false,
        ),
        isTrue,
      );
      expect(
        shouldPromptForRating(
          scanCount: 4,
          daysSinceInstall: 3,
          lastPromptDaysAgo: null,
          promptCount: 0,
          hasRated: false,
        ),
        isFalse,
      );
      expect(
        shouldPromptForRating(
          scanCount: 5,
          daysSinceInstall: 2,
          lastPromptDaysAgo: null,
          promptCount: 0,
          hasRated: false,
        ),
        isFalse,
      );
      expect(
        shouldPromptForRating(
          scanCount: 5,
          daysSinceInstall: 10,
          lastPromptDaysAgo: 59,
          promptCount: 1,
          hasRated: false,
        ),
        isFalse,
      );
      expect(
        shouldPromptForRating(
          scanCount: 5,
          daysSinceInstall: 10,
          lastPromptDaysAgo: 60,
          promptCount: 3,
          hasRated: false,
        ),
        isFalse,
      );
      expect(
        shouldPromptForRating(
          scanCount: 5,
          daysSinceInstall: 10,
          lastPromptDaysAgo: 60,
          promptCount: 1,
          hasRated: true,
        ),
        isFalse,
      );
      expect(
        buildShareText(AppConfig.storeUrl),
        'I scan documents with Doc Scanner. Try it: ${AppConfig.storeUrl}',
      );
    });

    test('StorageUsage totals, fractions, formatting, clearCache and isLowSpace', () {
      const StorageUsage empty = StorageUsage(
        documentsMb: 0,
        ocrLanguagesMb: 0,
        cacheMb: 0,
        trashMb: 0,
        localBackupsMb: 0,
      );
      expect(empty.totalMb, 0);
      expect(empty.fraction(StorageCategory.documents), 0);

      expect(formatSize(320 / 1024), '320 KB');
      expect(formatSize(842), '842 MB');
      expect(formatSize(1228.8), '1.2 GB');
      expect(formatSize(0), '0 MB');

      const StorageUsage sample = StorageUsage(
        documentsMb: 842,
        ocrLanguagesMb: 17,
        cacheMb: 142,
        trashMb: 10,
        localBackupsMb: 0,
      );
      final StorageUsage cleared = clearCache(sample);
      expect(cleared.cacheMb, 0);
      expect(cleared.documentsMb, 842);

      expect(isLowSpace(499.9), isTrue);
      expect(isLowSpace(500.0), isFalse);
    });

    test('Account rules: canConfirmDeletion, buildDeletionSteps, subscriptionWarning', () {
      expect(
        canConfirmDeletion(
          acknowledged: true,
          reauthenticated: true,
          inProgress: false,
        ),
        isTrue,
      );
      expect(
        canConfirmDeletion(
          acknowledged: false,
          reauthenticated: true,
          inProgress: false,
        ),
        isFalse,
      );
      expect(
        canConfirmDeletion(
          acknowledged: true,
          reauthenticated: false,
          inProgress: false,
        ),
        isFalse,
      );
      expect(
        canConfirmDeletion(
          acknowledged: true,
          reauthenticated: true,
          inProgress: true,
        ),
        isFalse,
      );

      expect(
        buildDeletionSteps(const DeleteAccountOptions(alsoDeleteDriveBackups: false))
            .length,
        3,
      );
      expect(
        buildDeletionSteps(const DeleteAccountOptions(alsoDeleteDriveBackups: true))
            .length,
        4,
      );
      expect(subscriptionWarningNeeded(AccountPlan.pro), isTrue);
      expect(subscriptionWarningNeeded(AccountPlan.free), isFalse);
    });
  });
}
