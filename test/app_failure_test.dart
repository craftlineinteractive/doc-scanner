import 'dart:async';
import 'dart:io';
import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/errors/failure_messages.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/feedback/app_error_view.dart';
import 'package:docscanner/dev/debug_state_params.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers/test_app_helper.dart';

class _DisabledDebugStates extends DebugStatesEnabledNotifier {
  @override
  bool build() => false;
}

void main() {
  group('failureFromError() mapping table', () {
    test('detects FileSystemException disk full via osError code 28 and 112 first', () {
      expect(
        failureFromError(
          const FileSystemException('Write failed', '/tmp/a', OSError('err', 28)),
        ),
        isA<StorageFullFailure>(),
      );
      expect(
        failureFromError(
          const FileSystemException('Write failed', r'C:\a', OSError('err', 112)),
        ),
        isA<StorageFullFailure>(),
      );
      expect(
        failureFromError(
          const FileSystemException('No space left on device'),
        ),
        isA<StorageFullFailure>(),
      );
      expect(
        failureFromError(
          const FileSystemException('Access denied', '/tmp/a', OSError('err', 13)),
        ),
        isA<StorageUnavailableFailure>(),
      );
    });

    test('maps PlatformException, Socket/Http, Timeout, Format, AppException and unknown', () {
      expect(
        failureFromError(PlatformException(code: 'PERMISSION_DENIED')),
        isA<PermissionDeniedFailure>(),
      );
      expect(
        failureFromError(PlatformException(code: 'PERMISSION_PERMANENTLY_DENIED')),
        isA<PermissionPermanentlyDeniedFailure>(),
      );
      expect(
        failureFromError(PlatformException(code: 'NOT_FOUND')),
        isA<NotFoundFailure>(),
      );
      expect(
        failureFromError(PlatformException(code: 'ENOENT')),
        isA<NotFoundFailure>(),
      );
      expect(
        failureFromError(PlatformException(code: 'SOME_WEIRD_CODE')),
        isA<UnknownFailure>(),
      );
      expect(
        failureFromError(const SocketException('Failed host lookup')),
        isA<OfflineFailure>(),
      );
      expect(
        failureFromError(const HttpException('502 Bad Gateway')),
        isA<NetworkFailure>(),
      );
      expect(
        failureFromError(TimeoutException('timed out')),
        isA<TimeoutFailure>(),
      );
      expect(
        failureFromError(const FormatException('bad json')),
        isA<InvalidDataFailure>(),
      );
      expect(
        failureFromError(const AppException(AppFailure.validation('Bad name'))),
        isA<ValidationFailure>(),
      );
      expect(failureFromError(StateError('boom')), isA<UnknownFailure>());
    });

    test('userMessage provides safe short English strings for every variant', () {
      const List<AppFailure> all = <AppFailure>[
        AppFailure.storageFull(),
        AppFailure.storageUnavailable(),
        AppFailure.permissionDenied(),
        AppFailure.permissionPermanentlyDenied(),
        AppFailure.offline(),
        AppFailure.timeout(),
        AppFailure.network(),
        AppFailure.notFound(),
        AppFailure.invalidData(),
        AppFailure.validation('Name is required'),
        AppFailure.cancelled(),
        AppFailure.unsupported(),
        AppFailure.unknown(),
      ];

      for (final AppFailure f in all) {
        final FailureMessage msg = userMessage(f);
        expect(msg.title, isNotEmpty);
        expect(msg.body, isNotEmpty);
        expect(msg.code, startsWith('ERR_'));
      }
    });
  });

  group('AppErrorView.fromFailure & debug gating', () {
    testWidgets('AppErrorView.fromFailure renders storage full copy cleanly', (
      WidgetTester tester,
    ) async {
      bool retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppErrorView.fromFailure(
              const AppFailure.storageFull(),
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text(FailureMessages.storageFull.title), findsOneWidget);
      expect(find.text(FailureMessages.storageFull.body), findsOneWidget);
      expect(find.text('Code: ${FailureMessages.storageFull.code}'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });

    testWidgets('debug state param for storageFullFailure respects debug gating', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildDemoApp(
          initialLocation: '/dev/system-preview?type=error&state=storageFullFailure',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(FailureMessages.storageFull.title), findsOneWidget);

      final router = createRouter(
        initialLocation: '/dev/system-preview?type=error&state=storageFullFailure',
        debugStatesEnabled: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            debugStatesEnabledProvider.overrideWith(_DisabledDebugStates.new),
            routerProvider.overrideWithValue(router),
          ],
          child: const DocScannerApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(FailureMessages.storageFull.title), findsNothing);
    });
  });
}
