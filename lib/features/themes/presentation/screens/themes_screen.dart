import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/app.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/theme_presets.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../export/application/export_options_provider.dart';
import '../../../settings/application/settings_provider.dart';
import '../../../settings/domain/app_settings.dart';
import '../../application/theme_providers.dart';
import '../widgets/theme_preset_card.dart';

/// Theme & accent colour picker with Light/Dark/System mode and AMOLED toggle.
class ThemesScreen extends ConsumerStatefulWidget {
  const ThemesScreen({
    super.key,
    this.initialDraftPresetId,
    this.initialDraftAmoled,
  });

  final AccentPresetId? initialDraftPresetId;
  final bool? initialDraftAmoled;

  @override
  ConsumerState<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends ConsumerState<ThemesScreen> {
  late AccentPreset _draftPreset;
  late bool _draftAmoled;

  @override
  void initState() {
    super.initState();
    _syncDraftFromState();
  }

  @override
  void didUpdateWidget(covariant ThemesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDraftPresetId != widget.initialDraftPresetId ||
        oldWidget.initialDraftAmoled != widget.initialDraftAmoled) {
      _syncDraftFromState();
    }
  }

  void _syncDraftFromState() {
    final AccentPreset activePreset = ref.read(accentPresetProvider);
    _draftPreset = widget.initialDraftPresetId != null
        ? AccentPresets.all.firstWhere(
            (AccentPreset p) => p.id == widget.initialDraftPresetId,
            orElse: () => activePreset,
          )
        : activePreset;
    _draftAmoled = widget.initialDraftAmoled ?? ref.read(amoledProvider);
  }

  bool _isEffectiveDark(ThemeMode mode, BuildContext context) {
    switch (mode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    }
  }

  ThemeChoice _modeToChoice(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return ThemeChoice.light;
      case ThemeMode.dark:
        return ThemeChoice.dark;
      case ThemeMode.system:
        return ThemeChoice.system;
    }
  }

  void _onModeSelected(ThemeMode mode) {
    ref.read(settingsProvider.notifier).setThemeChoice(_modeToChoice(mode));
  }

  void _applyTheme() {
    final bool isPremium = ref.read(isPremiumProvider);
    if (_draftPreset.isPremium && !isPremium) {
      context.push('${AppRoutes.premium}?plan=yearly');
      return;
    }
    ref.read(accentPresetProvider.notifier).applyPreset(_draftPreset);
    ref.read(amoledProvider.notifier).setAmoled(_draftAmoled);
    showAppSnackbar(context: context, message: 'Theme applied');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode currentMode = ref.watch(themeModeProvider);
    final AccentPreset activePreset = ref.watch(accentPresetProvider);
    final bool previewDark = _isEffectiveDark(currentMode, context);
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final bool isDarkApp = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Themes'),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenMargin,
                      AppSpacing.md,
                      AppSpacing.screenMargin,
                      AppSpacing.md,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _ThemeModeSegmentBar(
                        selected: currentMode,
                        onSelected: _onModeSelected,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenMargin,
                    ),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                            childAspectRatio: 0.78,
                          ),
                      delegate: SliverChildBuilderDelegate((
                        BuildContext context,
                        int index,
                      ) {
                        final AccentPreset preset = AccentPresets.all[index];
                        return ThemePresetCard(
                          preset: preset,
                          isSelected: _draftPreset.id == preset.id,
                          isActive: activePreset.id == preset.id,
                          previewDark: previewDark,
                          previewAmoled: _draftAmoled,
                          onTap: () => setState(() => _draftPreset = preset),
                        );
                      }, childCount: AccentPresets.all.length),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenMargin,
                      AppSpacing.lg,
                      AppSpacing.screenMargin,
                      AppSpacing.xl,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: AppRadii.roundedCard,
                          border: Border.all(color: docColors.hairline),
                          boxShadow: isDarkApp ? null : AppShadows.level1,
                        ),
                        child: Row(
                          children: <Widget>[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: previewDark
                                    ? docColors.primaryTint
                                    : docColors.surfaceSubdued,
                                borderRadius: AppRadii.roundedInput,
                              ),
                              child: Icon(
                                Symbols.contrast_rounded,
                                color: previewDark
                                    ? Theme.of(context).colorScheme.primary
                                    : muted,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: AppSwitch(
                                title: 'AMOLED pure black',
                                subtitle: previewDark
                                    ? 'Saves battery on OLED screens'
                                    : 'Available in dark mode',
                                value: previewDark ? _draftAmoled : false,
                                isEnabled: previewDark,
                                onChanged: previewDark
                                    ? (bool val) =>
                                          setState(() => _draftAmoled = val)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.md,
                AppSpacing.screenMargin,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: docColors.hairline)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: PrimaryButton(label: 'Apply', onPressed: _applyTheme),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeModeSegmentBar extends StatelessWidget {
  const _ThemeModeSegmentBar({
    required this.selected,
    required this.onSelected,
  });

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    const List<(ThemeMode, String)> options = <(ThemeMode, String)>[
      (ThemeMode.light, 'Light'),
      (ThemeMode.dark, 'Dark'),
      (ThemeMode.system, 'System'),
    ];

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedPill,
        border: Border.all(color: docColors.hairline),
      ),
      child: Row(
        children: options.map(((ThemeMode, String) option) {
          final bool isSelected = option.$1 == selected;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: '${option.$2} theme mode',
              child: Material(
                color: isSelected ? docColors.accentButton : Colors.transparent,
                borderRadius: AppRadii.roundedPill,
                child: InkWell(
                  borderRadius: AppRadii.roundedPill,
                  onTap: () => onSelected(option.$1),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(
                      option.$2,
                      style: AppTypography.labelMd.copyWith(
                        color: isSelected ? Colors.white : muted,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
