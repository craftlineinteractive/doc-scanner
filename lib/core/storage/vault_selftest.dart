import 'package:flutter/foundation.dart';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import 'free_space_source.dart';
import 'vault.dart';
import 'vault_layout.dart';
import 'vault_maintenance.dart';

/// Reserved document ID used strictly for rolled-back/self-cleaned vault checks.
const String kVaultSelfTestDocId = 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

/// Single step outcome recorded by [runVaultSelfTest].
class VaultSelfTestStep {
  const VaultSelfTestStep({required this.name, required this.passed});

  final String name;
  final bool passed;
}

/// Summary report produced by [runVaultSelfTest].
class VaultSelfTestReport {
  const VaultSelfTestReport({
    required this.layoutVersion,
    required this.freeSpaceKnown,
    required this.steps,
    this.orphanDryRun,
    this.failedStep,
  });

  final int layoutVersion;
  final bool freeSpaceKnown;
  final List<VaultSelfTestStep> steps;
  final SweepReport? orphanDryRun;
  final String? failedStep;

  bool get passed => failedStep == null;
}

/// Runs an end-to-end vault verification using reserved ID [kVaultSelfTestDocId]
/// and always cleans up all test files inside `finally`.
///
/// Logs counts and step names only — never paths or file names.
Future<VaultSelfTestReport> runVaultSelfTest({
  required Vault vault,
  required VaultMaintenance maintenance,
  FreeSpaceSource? freeSpaceSource,
}) async {
  const String page1 = '11111111111111111111111111111111';
  const String page2 = '22222222222222222222222222222222';
  const String copy1 = 'cccccccccccccccccccccccccccccccc';
  const String copy2 = 'dddddddddddddddddddddddddddddddd';
  const String missingSrc = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  final String relOrig = VaultLayout.pageOriginal(kVaultSelfTestDocId, page1, 'jpg');
  final String relProc = VaultLayout.pageProcessed(kVaultSelfTestDocId, page2, 'png');
  final String relCopy1 = VaultLayout.pageOriginal(kVaultSelfTestDocId, copy1, 'jpg');
  final String relCopy2 = VaultLayout.pageProcessed(kVaultSelfTestDocId, copy2, 'png');
  final String relMissing = VaultLayout.pageOriginal(kVaultSelfTestDocId, missingSrc, 'jpg');
  final String relCopyFail = VaultLayout.pageOriginal(
    kVaultSelfTestDocId,
    '99999999999999999999999999999999',
    'jpg',
  );

  bool freeKnown = false;
  if (freeSpaceSource != null) {
    try {
      freeKnown = (await freeSpaceSource.freeBytes()) != null;
    } catch (_) {
      freeKnown = false;
    }
  }

  final List<VaultSelfTestStep> steps = <VaultSelfTestStep>[];
  String currentStep = 'writeAndReadBytes';
  String? failedStep;
  SweepReport? dryRunReport;

  Future<void> recordStep(String name, Future<void> Function() action) async {
    currentStep = name;
    await action();
    steps.add(VaultSelfTestStep(name: name, passed: true));
  }

  try {
    await recordStep('writeAndReadBytes', () async {
      final Uint8List payload = Uint8List.fromList(<int>[10, 20, 30, 40, 50]);
      await vault.writeBytes(relOrig, payload);
      final Uint8List readBack = await vault.readBytes(relOrig);
      if (!listEquals(payload, readBack)) {
        throw StateError('Byte mismatch on initial write/read');
      }
    });

    await recordStep('writeStreamAndOverwrite', () async {
      final List<int> chunked = <int>[1, 2, 3, 4, 5, 6, 7, 8];
      await vault.writeStream(
        relProc,
        Stream<List<int>>.fromIterable(<List<int>>[
          chunked.sublist(0, 4),
          chunked.sublist(4),
        ]),
        expectedBytes: chunked.length,
      );
      final Uint8List overwritten = Uint8List.fromList(<int>[99, 98, 97]);
      await vault.writeBytes(relOrig, overwritten);
      if (!listEquals(await vault.readBytes(relOrig), overwritten)) {
        throw StateError('Overwrite mismatch');
      }
    });

    await recordStep('copyMany', () async {
      await vault.copyMany(<(String, String)>[
        (relOrig, relCopy1),
        (relProc, relCopy2),
      ]);
      if (!await vault.exists(relCopy1) || !await vault.exists(relCopy2)) {
        throw StateError('Copied files missing');
      }
    });

    await recordStep('failingCopyRollback', () async {
      await vault.delete(relCopy1);
      await vault.delete(relCopy2);
      bool threw = false;
      try {
        await vault.copyMany(<(String, String)>[
          (relOrig, relCopy1),
          (relProc, relCopy2),
          (relMissing, relCopyFail),
        ]);
      } on AppException {
        threw = true;
      }
      if (!threw) {
        throw StateError('Expected copyMany failure did not throw');
      }
      if (await vault.exists(relCopy1) || await vault.exists(relCopy2)) {
        throw StateError('copyMany rollback left files behind');
      }
    });

    await recordStep('deleteAll', () async {
      await vault.deleteDocumentDir(kVaultSelfTestDocId);
      if (await vault.exists(relOrig) || await vault.exists(relProc)) {
        throw StateError('Self-test files remained after delete');
      }
    });

    await recordStep('orphanDryRun', () async {
      dryRunReport = await maintenance.sweepOrphans(mode: SweepMode.dryRun);
    });
  } catch (_) {
    failedStep = currentStep;
    steps.add(VaultSelfTestStep(name: currentStep, passed: false));
  } finally {
    try {
      await vault.deleteDocumentDir(kVaultSelfTestDocId);
      final bool leftOver =
          await vault.exists(relOrig) ||
          await vault.exists(relProc) ||
          await vault.exists(relCopy1) ||
          await vault.exists(relCopy2);
      if (leftOver && failedStep == null) {
        failedStep = 'cleanupVerify';
        steps.add(const VaultSelfTestStep(name: 'cleanupVerify', passed: false));
      } else if (failedStep == null) {
        steps.add(const VaultSelfTestStep(name: 'cleanupVerify', passed: true));
      }
    } catch (_) {
      failedStep ??= 'cleanupVerify';
      steps.add(const VaultSelfTestStep(name: 'cleanupVerify', passed: false));
    }
  }

  AppLogger.instance.i('Vault self-test finished', <String, Object?>{
    'passed': failedStep == null,
    'stepCount': steps.length,
    'freeSpaceKnown': freeKnown,
  });

  return VaultSelfTestReport(
    layoutVersion: 1,
    freeSpaceKnown: freeKnown,
    steps: List<VaultSelfTestStep>.unmodifiable(steps),
    orphanDryRun: dryRunReport,
    failedStep: failedStep,
  );
}
