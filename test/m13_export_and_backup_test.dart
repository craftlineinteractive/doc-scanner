import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/features/backup/application/backup_controller.dart';
import 'package:docscanner/features/backup/application/backup_settings_provider.dart';
import 'package:docscanner/features/backup/application/restore_controller.dart';
import 'package:docscanner/features/backup/domain/backup_status.dart';
import 'package:docscanner/features/export/application/export_controller.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/export/domain/export_estimator.dart';
import 'package:docscanner/features/export/domain/export_format.dart';
import 'package:docscanner/features/export/domain/export_job.dart';
import 'package:docscanner/features/export/domain/export_options.dart';
import 'package:docscanner/features/export/domain/file_name_validator.dart';
import 'package:docscanner/features/export/domain/password_strength.dart';
import 'package:docscanner/features/system_states/application/network_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'helpers/test_app_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('M13 Pure Unit Tests — Export', () {
    test('estimateSizeMb & formatEstimatedSize return expected sizes', () {
      const ExportOptions base = ExportOptions(fileName: 'Rent_Agreement_2026');
      expect(
        estimateSizeMb(12, base.copyWith(quality: ExportQuality.low)),
        closeTo(1.08, 0.001),
      );
      expect(
        formatEstimatedSize(
          estimateSizeMb(12, base.copyWith(quality: ExportQuality.low)),
        ),
        '1.1 MB',
      );
      expect(
        formatEstimatedSize(
          estimateSizeMb(12, base.copyWith(quality: ExportQuality.medium)),
        ),
        '2.4 MB',
      );
      expect(
        formatEstimatedSize(
          estimateSizeMb(12, base.copyWith(quality: ExportQuality.high)),
        ),
        '3.4 MB',
      );

      final double searchable = estimateSizeMb(
        12,
        base.copyWith(quality: ExportQuality.high, searchablePdf: true),
      );
      expect(searchable, closeTo(3.36 * 1.1, 0.01));

      final double txtSize = estimateSizeMb(
        12,
        base.copyWith(format: ExportFormat.txt),
      );
      expect(txtSize, closeTo(0.036, 0.001));
      expect(formatEstimatedSize(txtSize), '37 KB');

      final double jpgHigh = estimateSizeMb(
        12,
        base.copyWith(
          format: ExportFormat.jpg,
          imageResolution: ExportResolution.original,
          imageQuality: 90,
        ),
      );
      final double jpgMed = estimateSizeMb(
        12,
        base.copyWith(
          format: ExportFormat.jpg,
          imageResolution: ExportResolution.medium,
          imageQuality: 50,
        ),
      );
      expect(jpgHigh, greaterThan(jpgMed));
    });

    test(
      'evaluatePasswordStrength handles empty, weak, good, strong & common',
      () {
        expect(evaluatePasswordStrength('').level, PasswordStrengthLevel.empty);
        expect(
          evaluatePasswordStrength('Abc123').level,
          PasswordStrengthLevel.weak,
        );
        expect(
          evaluatePasswordStrength('password').level,
          PasswordStrengthLevel.weak,
        );
        expect(
          evaluatePasswordStrength('12345678').level,
          PasswordStrengthLevel.weak,
        );
        expect(
          evaluatePasswordStrength('qwerty123').level,
          PasswordStrengthLevel.weak,
        );
        expect(
          evaluatePasswordStrength('secure2026').level,
          PasswordStrengthLevel.good,
        );
        expect(
          evaluatePasswordStrength('DocScan#2026!').level,
          PasswordStrengthLevel.strong,
        );
      },
    );

    test(
      'FileNameValidator rejects invalid names & accepts trimmed valid names',
      () {
        expect(FileNameValidator.validate('').isValid, isFalse);
        expect(FileNameValidator.validate('   ').isValid, isFalse);
        expect(FileNameValidator.validate('.hidden').isValid, isFalse);
        expect(FileNameValidator.validate('doc/name').isValid, isFalse);
        expect(FileNameValidator.validate('a' * 81).isValid, isFalse);

        final valid = FileNameValidator.validate('  Rent_Agreement_2026  ');
        expect(valid.isValid, isTrue);
        expect(valid.trimmed, 'Rent_Agreement_2026');
      },
    );

    test(
      'ExportController runs to success, supports cancel, and supports forced failure',
      () async {
        final ProviderContainer container = createDemoContainer(
          overrides: [
            exportStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 2),
            ),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(exportOptionsProvider.notifier)
            .configure(title: 'Rent Agreement 2026', pageCount: 4);

        final ExportController controller = container.read(
          exportControllerProvider.notifier,
        );
        expect(container.read(exportControllerProvider), isA<ExportIdle>());

        controller.startExport(destination: ExportDestination.device);
        expect(container.read(exportControllerProvider), isA<ExportRunning>());

        await Future<void>.delayed(const Duration(milliseconds: 40));
        final ExportJobState doneState = container.read(
          exportControllerProvider,
        );
        expect(doneState, isA<ExportSuccess>());
        expect(
          (doneState as ExportSuccess).result.fileName,
          'Rent_Agreement_2026.pdf',
        );

        controller.startExport(destination: ExportDestination.device);
        controller.cancel();
        expect(
          container.read(exportControllerProvider),
          isA<ExportCancelled>(),
        );

        controller.startExport(
          destination: ExportDestination.device,
          forcedFailureReason: 'Not enough storage space',
        );
        await Future<void>.delayed(const Duration(milliseconds: 40));
        final ExportJobState failedState = container.read(
          exportControllerProvider,
        );
        expect(failedState, isA<ExportFailed>());
        expect(
          (failedState as ExportFailed).reason,
          'Not enough storage space',
        );
      },
    );
  });

  group('M13 Pure Unit Tests — Backup & Sync', () {
    test('BackupController keeps signedOut state when user is null', () {
      final ProviderContainer container = createEmptyContainer(
        overrides: [
          backupStepDurationProvider.overrideWithValue(
            const Duration(milliseconds: 1),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(backupControllerProvider), isA<BackupSignedOut>());
      container.read(backupControllerProvider.notifier).startBackup();
      expect(container.read(backupControllerProvider), isA<BackupSignedOut>());
    });

    test(
      'BackupController transitions running, pause, resume, cancel, complete, wifiOnly, errors & restore',
      () async {
        final ProviderContainer container = createDemoContainer(
          overrides: [
            backupStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 1),
            ),
          ],
        );
        addTearDown(container.dispose);

        final BackupController controller = container.read(
          backupControllerProvider.notifier,
        );
        expect(
          container.read(backupControllerProvider),
          isA<BackupNeverBackedUp>(),
        );

        controller.startBackup();
        expect(container.read(backupControllerProvider), isA<BackupRunning>());

        controller.pause();
        expect(container.read(backupControllerProvider), isA<BackupPaused>());

        controller.resume();
        expect(container.read(backupControllerProvider), isA<BackupRunning>());

        controller.cancel();
        expect(
          container.read(backupControllerProvider),
          isA<BackupNeverBackedUp>(),
        );

        controller.startBackup();
        for (
          int i = 0;
          i < 60 && container.read(backupControllerProvider) is! BackupComplete;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
        expect(container.read(backupControllerProvider), isA<BackupComplete>());

        // Wi-Fi only + mobile data -> waitingForWifi, retry overrides for run
        container.read(isMobileDataProvider.notifier).setMobileData(true);
        container.read(backupSettingsProvider.notifier).setWifiOnly(true);
        controller.startBackup();
        final BackupState wifiWait = container.read(backupControllerProvider);
        expect(wifiWait, isA<BackupError>());
        expect((wifiWait as BackupError).kind, BackupErrorKind.waitingForWifi);

        controller.retryAfterError();
        expect(container.read(backupControllerProvider), isA<BackupRunning>());
        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect(container.read(backupControllerProvider), isA<BackupComplete>());

        // Forced errors check
        for (final BackupErrorKind kind in BackupErrorKind.values) {
          controller.setForcedError(kind);
          controller.startBackup();
          final BackupState err = container.read(backupControllerProvider);
          expect(err, isA<BackupError>());
          expect((err as BackupError).kind, kind);
        }

        // Restore flow completes cleanly
        controller.restore('snap_pixel8_oct10');
        expect(
          container.read(restoreControllerProvider),
          isA<RestoreRunning>(),
        );
        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(
          container.read(restoreControllerProvider),
          isA<RestoreSuccess>(),
        );
      },
    );
  });

  group('M13 Widget & Navigation Tests', () {
    Future<void> pumpApp(
      WidgetTester tester, {
      required String initialLocation,
      bool unlockPro = false,
    }) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createRouter(initialLocation: initialLocation);
      final container = createDemoContainer(
        overrides: [
          routerProvider.overrideWithValue(router),
          if (unlockPro)
            isPremiumProvider.overrideWith(PremiumUnlockedNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DocScannerApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }

    testWidgets(
      'ExportSheet JPG/PNG/TXT/Word options and long-image counter update live',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '${AppRoutes.export}?format=pdf',
        );
        await tester.pumpAndSettle();

        expect(find.text('Rent Agreement 2026 • 12 pages'), findsOneWidget);
        expect(find.text('Estimated size: 3.4 MB'), findsOneWidget);

        await tester.tap(find.text('JPG'));
        await tester.pumpAndSettle();
        expect(find.text('12 images will be created'), findsOneWidget);
        expect(find.byType(Slider), findsOneWidget);

        final Finder mergeSwitch = find.text(
          'Merge all pages into one long image',
        );
        await tester.ensureVisible(mergeSwitch);
        await tester.tap(mergeSwitch);
        await tester.pumpAndSettle();
        expect(find.text('1 image will be created'), findsOneWidget);

        await tester.tap(find.text('PNG'));
        await tester.pumpAndSettle();
        expect(find.text('Lossless'), findsOneWidget);

        await tester.tap(find.text('TXT'));
        await tester.pumpAndSettle();
        expect(
          find.text('Text is extracted from the scanned pages using OCR.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Word'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Pages are converted to an editable document using OCR. Layout may differ.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Password protect routes free users to Paywall and opens SetPasswordDialog for Pro users',
      (WidgetTester tester) async {
        await pumpApp(
          tester,
          initialLocation: '${AppRoutes.export}?format=pdf',
        );
        await tester.pumpAndSettle();

        final Finder passRow = find.text('Password protect');
        await tester.ensureVisible(passRow);
        await tester.tap(passRow);
        await tester.pumpAndSettle();
        expect(find.text('Doc Scanner Pro'), findsOneWidget);

        await pumpApp(
          tester,
          initialLocation: '${AppRoutes.export}?format=pdf',
          unlockPro: true,
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Password protect'));
        await tester.tap(find.text('Password protect'));
        await tester.pumpAndSettle();

        expect(find.text('Protect PDF'), findsOneWidget);
        final Finder dialogFields = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(dialogFields.first, 'StrongPass1!');
        await tester.enterText(dialogFields.last, 'Different');
        await tester.pumpAndSettle();
        expect(find.text("Passwords don't match"), findsOneWidget);

        await tester.enterText(dialogFields.last, 'StrongPass1!');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Set password'));
        await tester.pumpAndSettle();
        expect(find.text('Protect PDF'), findsNothing);
      },
    );

    testWidgets(
      'Settings Cloud Sync row and Drawer Google Drive header navigate to Backup and Sync',
      (WidgetTester tester) async {
        await pumpApp(tester, initialLocation: AppRoutes.settings);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cloud Sync'));
        await tester.pumpAndSettle();
        expect(find.text('Backup and Sync'), findsOneWidget);

        await pumpApp(tester, initialLocation: AppRoutes.home);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Symbols.menu_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Google Drive'));
        await tester.pumpAndSettle();
        expect(find.text('Backup and Sync'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 0 regression: SetPasswordDialog eye icon stays compact at trailing edge and query swaps replace modals cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createRouter(
          initialLocation: '${AppRoutes.export}?state=passwordEmpty',
        );
        final container = createDemoContainer(
          overrides: [routerProvider.overrideWithValue(router)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        final Finder eyeIcon = find.byIcon(Symbols.visibility_rounded).first;
        final Finder field = find.byType(TextField).first;
        final Rect fieldRect = tester.getRect(field);
        final Rect eyeRect = tester.getRect(eyeIcon);
        // Eye icon must sit near the trailing edge rather than centered across the field.
        expect(eyeRect.center.dx, greaterThan(fieldRect.center.dx + 60));

        // Navigating to another query param replaces the modal without stacking.
        router.go('${AppRoutes.export}?format=jpg');
        await tester.pumpAndSettle();
        expect(find.text('Protect PDF'), findsNothing);
        expect(find.text('12 images will be created'), findsOneWidget);

        router.go('${AppRoutes.export}?format=txt');
        await tester.pumpAndSettle();
        expect(find.text('12 images will be created'), findsNothing);
        expect(
          find.text('Text is extracted from the scanned pages using OCR.'),
          findsOneWidget,
        );

        // Same query swap cleanly replaces modals on BackupSyncScreen.
        router.go('${AppRoutes.backup}?state=restoreSheet');
        await tester.pumpAndSettle();
        expect(find.text('Pixel 8'), findsWidgets);

        router.go('${AppRoutes.backup}?state=frequencySheet');
        await tester.pumpAndSettle();
        expect(find.text('Pixel 8'), findsNothing);
        expect(find.text('Auto backup frequency'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 0 interactive checks: Export mid-cancel, Home DocOptions Export, Backup pause/cancel, Use mobile data, Restore cancel',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createRouter(
          initialLocation: '${AppRoutes.export}?format=pdf',
        );
        final container = createDemoContainer(
          overrides: [
            routerProvider.overrideWithValue(router),
            exportStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 250),
            ),
            backupStepDurationProvider.overrideWithValue(
              const Duration(milliseconds: 250),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const DocScannerApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Start export and cancel mid-progress.
        await tester.tap(find.text('Save to device'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Creating PDF...'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Creating PDF...'), findsNothing);
        expect(find.text('Export cancelled'), findsOneWidget);
        expect(find.text('Exported successfully'), findsNothing);

        // Home DocumentOptionsSheet "Export" opens ExportSheet.
        router.go('${AppRoutes.home}?state=docOptions');
        await tester.pumpAndSettle();
        final Finder exportRow = find.text('Export');
        await tester.ensureVisible(exportRow);
        await tester.tap(exportRow);
        await tester.pumpAndSettle();
        expect(find.text('Save to device'), findsOneWidget);
        await tester.tap(find.byIcon(Symbols.close_rounded).last);
        await tester.pumpAndSettle();

        // Backup: Use mobile data -> starts running -> Pause -> Resume -> Cancel confirm.
        router.go('${AppRoutes.backup}?state=waitingForWifi');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use mobile data'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Pause'), findsOneWidget);
        await tester.tap(find.text('Pause'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Paused'), findsOneWidget);
        await tester.tap(find.text('Resume'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Cancel backup?'), findsOneWidget);
        await tester.tap(find.text('Cancel backup'));
        await tester.pumpAndSettle();
        expect(find.text('Back up now'), findsOneWidget);

        // Restore sheet -> start Restore -> Cancel mid-progress.
        router.go('${AppRoutes.backup}?state=restoreSheet');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Restoring backup...'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Cancel'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Restoring backup...'), findsNothing);
        expect(find.text('Restore cancelled'), findsOneWidget);
      },
    );
  });
}
