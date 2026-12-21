import '../../core/storage/app_directories.dart';
import '../../core/storage/free_space_source.dart';
import '../../core/storage/method_channel_free_space.dart';
import '../../core/storage/vault.dart';
import '../../core/storage/vault_maintenance.dart';
import '../../core/storage/vault_selftest.dart';

/// Runs the vault self-test once at startup when `STORAGE_SELFTEST=true` and
/// emits a single status line with zero paths or user data.
Future<void> runBootStorageSelfTest() async {
  try {
    final AppDirectories dirs = await AppDirectories.resolveProduction();
    const FreeSpaceSource freeSource = MethodChannelFreeSpaceSource();
    final Vault vault = Vault(directories: dirs, freeSpaceSource: freeSource);
    final VaultMaintenance maintenance = VaultMaintenance(
      directories: dirs,
      vault: vault,
    );
    final VaultSelfTestReport report = await runVaultSelfTest(
      vault: vault,
      maintenance: maintenance,
      freeSpaceSource: freeSource,
    );
    final String freeLabel = report.freeSpaceKnown ? 'known' : 'unknown';
    if (report.passed) {
      // Guarded behind compile-time const bool.fromEnvironment('STORAGE_SELFTEST').
      // ignore: avoid_print
      print('STORAGE_SELFTEST PASS layout=${report.layoutVersion} free=$freeLabel');
    } else {
      // Guarded behind compile-time const bool.fromEnvironment('STORAGE_SELFTEST').
      // ignore: avoid_print
      print('STORAGE_SELFTEST FAIL step=${report.failedStep}');
    }
  } catch (_) {
    // Guarded behind compile-time const bool.fromEnvironment('STORAGE_SELFTEST').
    // ignore: avoid_print
    print('STORAGE_SELFTEST FAIL step=open');
  }
}
