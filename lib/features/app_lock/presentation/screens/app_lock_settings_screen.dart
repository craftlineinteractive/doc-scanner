import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/dialogs/radio_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/application/library_store.dart';
import '../../application/app_lock_providers.dart';
import '../../domain/app_lock_settings.dart';
import '../../domain/auto_lock_policy.dart';
import '../../domain/biometric_policy.dart';

/// Settings screen for configuring App Lock PIN, biometrics, timeout, and preview privacy.
class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<AppLockSettingsScreen> createState() =>
      _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends ConsumerState<AppLockSettingsScreen> {
  BiometricAvailability _availability = BiometricAvailability.available;
  bool _bioBusy = false;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialState == 'turnOffDialog') {
        _confirmTurnOff();
      } else if (widget.initialState == 'timeoutDialog') {
        _showTimeoutDialog();
      }
    });
  }

  Future<void> _loadAvailability() async {
    final BiometricAvailability avail = await ref
        .read(biometricProvider)
        .availability();
    if (mounted) {
      setState(() => _availability = avail);
    }
  }

  Future<void> _enableAppLock() async {
    await context.push<bool>(AppRoutes.pinSetup);
  }

  Future<void> _disableAppLock() async {
    final bool? verified = await context.push<bool>(
      '${AppRoutes.pinVerify}?purpose=turnOff',
    );
    if (verified != true || !mounted) return;
    await _confirmTurnOff();
  }

  Future<void> _confirmTurnOff() async {
    final bool? ok = await ConfirmDialog.show(
      context: context,
      title: 'Turn off app lock?',
      message:
          'Locked documents will stay locked, but nothing will ask for a PIN until you set one again.',
      confirmLabel: 'Turn off',
      cancelLabel: 'Cancel',
      isDestructive: true,
    );
    if (ok == true) {
      await ref.read(appLockSettingsProvider.notifier).turnOff(clearPin: true);
      if (mounted) {
        showAppSnackbar(context: context, message: 'App lock turned off');
      }
    }
  }

  Future<void> _changePin() async {
    final bool? verified = await context.push<bool>(
      '${AppRoutes.pinVerify}?purpose=changePin',
    );
    if (verified != true || !mounted) return;
    await context.push<bool>('${AppRoutes.pinSetup}?change=true');
  }

  Future<void> _toggleBiometric(bool next) async {
    if (_bioBusy) return;
    if (!next) {
      ref.read(appLockSettingsProvider.notifier).setBiometricEnabled(false);
      return;
    }
    setState(() => _bioBusy = true);
    final bool ok = await ref
        .read(biometricProvider)
        .authenticate("Confirm it's you");
    if (!mounted) return;
    setState(() => _bioBusy = false);
    if (ok) {
      ref.read(appLockSettingsProvider.notifier).setBiometricEnabled(true);
    } else {
      showAppSnackbar(
        context: context,
        message: 'Fingerprint or face not recognised',
      );
    }
  }

  Future<void> _showTimeoutDialog() async {
    final AutoLockTimeout current = ref.read(appLockSettingsProvider).timeout;
    final AutoLockTimeout? picked = await RadioDialog.show<AutoLockTimeout>(
      context: context,
      title: 'Lock app',
      options: AutoLockTimeout.values,
      initialValue: current,
      optionLabels: <AutoLockTimeout, String>{
        for (final AutoLockTimeout t in AutoLockTimeout.values) t: t.label,
      },
    );
    if (picked != null) {
      ref.read(appLockSettingsProvider.notifier).setTimeout(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final AppLockSettings settings = ref.watch(appLockSettingsProvider);
    final int lockedDocCount = ref.watch(
      libraryStoreProvider.select(
        (s) => s.documents.where((d) => d.isLocked).length,
      ),
    );
    final bool bioAvailable =
        _availability == BiometricAvailability.available;

    return Scaffold(
      appBar: const BackTitleBar(title: 'App Lock'),
      body: ListView(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        children: <Widget>[
          if (!settings.enabled) ...<Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: AppRadii.roundedCard,
                  border: Border.all(color: docColors.hairline),
                ),
                child: Column(
                  children: <Widget>[
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: docColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Symbols.shield_lock_rounded,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Protect Doc Scanner with a PIN',
                      style: AppTypography.headlineSm.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      "Your PIN is stored only on this device. We can't reset it for you.",
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            SettingsSection(
              title: 'SECURITY',
              children: <Widget>[
                SettingsTile(
                  title: 'App lock',
                  subtitle: 'Require a PIN to open Doc Scanner',
                  icon: const Icon(Symbols.lock_rounded),
                  onTap: _enableAppLock,
                  trailing: Switch.adaptive(
                    value: false,
                    onChanged: (_) => _enableAppLock(),
                  ),
                ),
              ],
            ),
          ] else ...<Widget>[
            SettingsSection(
              title: 'SECURITY',
              children: <Widget>[
                SettingsTile(
                  title: 'App lock',
                  subtitle: 'Require a PIN to open Doc Scanner',
                  icon: const Icon(Symbols.lock_rounded),
                  onTap: _disableAppLock,
                  trailing: Switch.adaptive(
                    value: true,
                    onChanged: (_) => _disableAppLock(),
                  ),
                ),
                SettingsTile(
                  title: 'Change PIN',
                  subtitle: 'Update your 4–6 digit PIN',
                  icon: const Icon(Symbols.pin_rounded),
                  onTap: _changePin,
                ),
                SettingsTile(
                  title: 'Unlock with fingerprint or face',
                  subtitle: bioAvailable
                      ? 'Use biometrics instead of typing your PIN'
                      : (_availability.unavailableMessage ?? ''),
                  icon: const Icon(Symbols.fingerprint_rounded),
                  onTap: bioAvailable
                      ? () => _toggleBiometric(!settings.biometricEnabled)
                      : null,
                  trailing: Switch.adaptive(
                    value: settings.biometricEnabled,
                    onChanged: bioAvailable ? _toggleBiometric : null,
                  ),
                ),
                SettingsTile(
                  title: 'Lock app',
                  subtitle: 'When to lock after leaving Doc Scanner',
                  icon: const Icon(Symbols.timer_rounded),
                  valueText: settings.timeout.label,
                  onTap: _showTimeoutDialog,
                ),
                SettingsTile(
                  title: 'Hide app preview in recent apps',
                  subtitle: 'Shows a blank screen in the app switcher',
                  icon: const Icon(Symbols.visibility_off_rounded),
                  onTap: () => ref
                      .read(appLockSettingsProvider.notifier)
                      .setHideRecentPreview(!settings.hideRecentPreview),
                  trailing: Switch.adaptive(
                    value: settings.hideRecentPreview,
                    onChanged: ref
                        .read(appLockSettingsProvider.notifier)
                        .setHideRecentPreview,
                  ),
                ),
              ],
            ),
            SettingsSection(
              title: 'DOCUMENTS',
              children: <Widget>[
                SettingsTile(
                  title: 'Locked documents: $lockedDocCount',
                  subtitle: 'Lock a document from its menu',
                  icon: const Icon(Symbols.lock_outline_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
