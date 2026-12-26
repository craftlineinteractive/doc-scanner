import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../application/storage_providers.dart';
import '../../application/storage_telemetry_provider.dart';
import '../../domain/storage_usage.dart';
import '../widgets/storage_header_card.dart';

class StorageScreen extends ConsumerStatefulWidget {
  const StorageScreen({super.key});

  @override
  ConsumerState<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends ConsumerState<StorageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(storageTelemetryProvider.notifier).refresh();
      }
    });
  }

  Future<void> _confirmClearCache(BuildContext context) async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Clear cache?',
      message:
          'Temporary files will be deleted. Your documents are not affected.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Clear',
      isDestructive: false,
    );
    if (confirmed == true && context.mounted) {
      final bool cleared = await ref
          .read(storageControllerProvider.notifier)
          .clearCache();
      if (cleared && context.mounted) {
        showAppSnackbar(context: context, message: 'Cache cleared');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Deleting, restoring and purging change files too, so measure again.
    for (final StreamProvider<int> bytes in <StreamProvider<int>>[
      libraryActiveBytesProvider,
      libraryTrashedBytesProvider,
    ]) {
      ref.listen(bytes, (AsyncValue<int>? before, AsyncValue<int> now) {
        if (before?.value != null && before?.value != now.value) {
          unawaited(ref.read(storageTelemetryProvider.notifier).refresh());
        }
      });
    }
    final StorageUsage usage = ref.watch(storageUsageProvider);
    final double? freeMb = ref.watch(effectiveFreeMbProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(large: true, title: 'Storage'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  StorageHeaderCard(usage: usage, freeMb: freeMb),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: AppRadii.roundedCard,
                    ),
                    child: Column(
                      children: StorageCategory.values
                          .map(
                            (StorageCategory c) =>
                                StorageLegendRow(category: c, usage: usage),
                          )
                          .toList(),
                    ),
                  ),
                  if (isLowSpace(freeMb)) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(
                      icon: Icon(Symbols.storage_rounded),
                      title: 'Low device storage',
                      subtitle: 'Your device is running low on space.',
                      isWarning: true,
                      subtitleMaxLines: 8,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SettingsSection(
                    isInset: false,
                    title: 'Manage storage',
                    children: <Widget>[
                      SettingsTile(
                        title: 'Clear cache',
                        subtitle: 'Temporary preview and render files',
                        valueText: formatSize(usage.cacheMb),
                        icon: const Icon(Symbols.cleaning_services_rounded),
                        onTap: () => _confirmClearCache(context),
                      ),
                      SettingsTile(
                        title: 'Empty trash',
                        subtitle: 'Review or permanently delete items',
                        valueText: formatSize(usage.trashMb),
                        icon: const Icon(Symbols.delete_sweep_rounded),
                        onTap: () => context.push(AppRoutes.trash),
                      ),
                      SettingsTile(
                        title: 'Manage OCR languages',
                        subtitle: 'Remove unused offline language packs',
                        valueText: formatSize(usage.ocrLanguagesMb),
                        icon: const Icon(Symbols.translate_rounded),
                        onTap: () => context.push(AppRoutes.ocrLanguages),
                      ),
                      SettingsTile(
                        title: 'Local backups',
                        subtitle: 'Exported archive bundles on device',
                        valueText: formatSize(usage.localBackupsMb),
                        icon: const Icon(Symbols.folder_zip_rounded),
                        onTap: () => context.push(AppRoutes.localBackup),
                      ),
                      const SettingsTile(
                        title: 'Trash keeps items for 30 days',
                        subtitle: 'Automatic cleanup after 30 days',
                        icon: Icon(Symbols.schedule_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
