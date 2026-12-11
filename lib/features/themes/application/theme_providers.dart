import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme_presets.dart';
import '../../export/application/export_options_provider.dart';

/// Manages the active [AccentPreset] for the application theme.
class AccentPresetNotifier extends Notifier<AccentPreset> {
  @override
  AccentPreset build() => AccentPresets.indigo;

  /// Attempts to activate [preset]; returns `false` if gated by Pro status.
  bool applyPreset(AccentPreset preset) {
    final bool isPremium = ref.read(isPremiumProvider);
    if (preset.isPremium && !isPremium) {
      return false;
    }
    state = preset;
    return true;
  }

  /// Sets [preset] directly (used only by scoped gallery preview scopes).
  void setForPreview(AccentPreset preset) => state = preset;
}

/// Gallery override for previewing a fixed [AccentPreset].
class FixedAccentPresetNotifier extends AccentPresetNotifier {
  FixedAccentPresetNotifier(this.preset);
  final AccentPreset preset;

  @override
  AccentPreset build() => preset;
}

final NotifierProvider<AccentPresetNotifier, AccentPreset>
accentPresetProvider = NotifierProvider<AccentPresetNotifier, AccentPreset>(
  AccentPresetNotifier.new,
);

/// Manages AMOLED pure-black dark mode preference.
class AmoledNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setAmoled(bool value) => state = value;
  void toggle() => state = !state;
}

/// Gallery override for enabling AMOLED mode inside a scoped preview.
class FixedAmoledNotifier extends AmoledNotifier {
  FixedAmoledNotifier(this.enabled);
  final bool enabled;

  @override
  bool build() => enabled;
}

final NotifierProvider<AmoledNotifier, bool> amoledProvider =
    NotifierProvider<AmoledNotifier, bool>(AmoledNotifier.new);
