import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/doc_colors.dart';
import '../../core/widgets/buttons/secondary_button.dart';
import '../../core/widgets/inputs/app_switch.dart';
import '../demo_data_scope.dart';
import '../frame_timing_logger.dart';
import '../../app/routes.dart';
import 'gallery_entries.dart';

/// Debug-only gallery listing every screen and modal grouped by numbered mockup folder.
class UiGalleryScreen extends ConsumerWidget {
  const UiGalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDebugMode) {
      return const Scaffold(
        body: Center(
          child: Text('UI Gallery is only available in debug mode.'),
        ),
      );
    }

    final DocColors docColors = context.docColors;
    final bool frameTimingOn = ref.watch(frameTimingEnabledProvider);
    final bool demoEnabled = ref.watch(demoDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('UI Gallery'),
        actions: <Widget>[
          IconButton(
            tooltip: frameTimingOn
                ? 'Disable frame timing logger'
                : 'Enable frame timing logger',
            onPressed: () => ref
                .read(frameTimingEnabledProvider.notifier)
                .toggle(!frameTimingOn),
            icon: Icon(
              Symbols.speed_rounded,
              color: frameTimingOn
                  ? Theme.of(context).colorScheme.primary
                  : context.mutedText,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screenMargin),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: docColors.primaryTint,
                borderRadius: AppRadii.roundedPill,
              ),
              child: Text(
                'DEBUG ONLY',
                style: AppTypography.labelSm.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding: AppSpacing.screenListPadding,
        itemCount: kGallerySections.length + 2,
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            return _DemoDataControlCard(
              demoEnabled: demoEnabled,
              onToggleDemo: (bool val) {
                DemoDataController.instance.setDemoEnabled(val);
              },
              onOpenEmptyApp: () {
                DemoDataController.instance.openEmptyApp(
                  fallbackRouter: GoRouter.maybeOf(context),
                );
              },
            );
          }
          if (index == 1) {
            return _DeveloperToolsCard(
              docColors: docColors,
              onOpenDatabase: () => context.push(AppRoutes.databaseDev),
              onOpenLibrary: () => context.push(AppRoutes.libraryDev),
              onOpenStorage: () => context.push(AppRoutes.storageDev),
              onOpenScanLab: () => context.push(AppRoutes.scanLab),
            );
          }
          final GallerySection section = kGallerySections[index - 2];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.md,
                  bottom: AppSpacing.sm,
                  left: AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: section.number == '00'
                            ? AppColors.gold
                            : docColors.accentButton,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        section.number,
                        style: AppTypography.labelSm.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      section.title,
                      style: AppTypography.headlineSm.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Theme.of(context).cardTheme.color,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.roundedCard,
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: section.items.length,
                  separatorBuilder: (BuildContext context, int i) =>
                      Divider(color: docColors.hairline, height: 1),
                  itemBuilder: (BuildContext context, int itemIndex) {
                    final GalleryEntry item = section.items[itemIndex];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      title: Text(
                        item.title,
                        style: AppTypography.labelMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        item.subtitle,
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (item.badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: docColors.primaryTint,
                                borderRadius: AppRadii.roundedPill,
                              ),
                              child: Text(
                                item.badge!,
                                style: AppTypography.labelSm.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          Icon(
                            Symbols.chevron_right_rounded,
                            size: 20,
                            color: context.mutedText,
                          ),
                        ],
                      ),
                      onTap: () {
                        context.push(item.route);
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          );
        },
      ),
    );
  }
}

class _DemoDataControlCard extends StatelessWidget {
  const _DemoDataControlCard({
    required this.demoEnabled,
    required this.onToggleDemo,
    required this.onOpenEmptyApp,
  });

  final bool demoEnabled;
  final ValueChanged<bool> onToggleDemo;
  final VoidCallback onOpenEmptyApp;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppSwitch(
            title: 'Demo data',
            subtitle: demoEnabled
                ? 'Fixture documents, folders, tags & history active'
                : 'Empty fresh-install state active',
            value: demoEnabled,
            onChanged: onToggleDemo,
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Open app with empty data',
            icon: const Icon(Symbols.restart_alt_rounded, size: 18),
            onPressed: onOpenEmptyApp,
          ),
        ],
      ),
    );
  }
}

class _DeveloperToolsCard extends StatelessWidget {
  const _DeveloperToolsCard({
    required this.docColors,
    required this.onOpenDatabase,
    required this.onOpenLibrary,
    required this.onOpenStorage,
    required this.onOpenScanLab,
  });

  final DocColors docColors;
  final VoidCallback onOpenDatabase;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenStorage;
  final VoidCallback onOpenScanLab;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(
              bottom: AppSpacing.sm,
              left: AppSpacing.xs,
            ),
            child: Text(
              'Developer tools',
              style: AppTypography.labelMd.copyWith(
                color: context.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Material(
            color: Theme.of(context).cardTheme.color,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.roundedCard,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Icon(
                    Symbols.database_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    'Database Diagnostics',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Schema version, pragmas, counts & rolled-back self-test',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                    ),
                  ),
                  trailing: Icon(
                    Symbols.chevron_right_rounded,
                    size: 20,
                    color: context.mutedText,
                  ),
                  onTap: onOpenDatabase,
                ),
                Divider(color: docColors.hairline, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Icon(
                    Symbols.library_books_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    'Library Diagnostics',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Seed dead5eed data, wipe, check invariants & slow merge',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                    ),
                  ),
                  trailing: Icon(
                    Symbols.chevron_right_rounded,
                    size: 20,
                    color: context.mutedText,
                  ),
                  onTap: onOpenLibrary,
                ),
                Divider(color: docColors.hairline, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Icon(
                    Symbols.folder_managed_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    'Vault & Storage Diagnostics',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Layout v1, area byte counts, free space & self-test',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                    ),
                  ),
                  trailing: Icon(
                    Symbols.chevron_right_rounded,
                    size: 20,
                    color: context.mutedText,
                  ),
                  onTap: onOpenStorage,
                ),
                Divider(color: docColors.hairline, height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: Icon(
                    Symbols.document_scanner_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    'Scan Lab',
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Run engine stages on test pages, with times & memory',
                    style: AppTypography.bodySm.copyWith(
                      color: context.mutedText,
                    ),
                  ),
                  trailing: Icon(
                    Symbols.chevron_right_rounded,
                    size: 20,
                    color: context.mutedText,
                  ),
                  onTap: onOpenScanLab,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
