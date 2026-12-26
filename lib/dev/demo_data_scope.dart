import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import '../app/app.dart';
import '../app/app_router.dart';
import '../app/bootstrap.dart';
import '../app/bootstrap_settings.dart';
import '../app/providers/boot_settings_loader.dart';
import '../app/providers/production_overrides.dart';
import '../app/routes.dart';
import '../core/database/database_opener.dart';
import '../features/home/application/home_providers.dart';
import 'fixtures/demo_overrides.dart';

/// Debug-only flag indicating whether demo fixture data is active.
/// Always `false` in release builds and un-overridden fresh scopes.
final Provider<bool> demoDataProvider = Provider<bool>((Ref ref) => false);

class DemoDataState {
  const DemoDataState({
    required this.enabled,
    this.initialRoute,
    this.revision = 0,
  });

  final bool enabled;
  final String? initialRoute;
  final int revision;
}

/// Manages toggling demo fixture overrides and rebuilding the root [ProviderScope]
/// so all feature state resets cleanly.
class DemoDataController extends ValueNotifier<DemoDataState> {
  DemoDataController._() : super(const DemoDataState(enabled: kDebugMode));

  static final DemoDataController instance = DemoDataController._();

  bool _rootMounted = false;

  void setDemoEnabled(bool enabled, {String? targetRoute}) {
    if (kReleaseMode) return;
    value = DemoDataState(
      enabled: enabled,
      initialRoute: targetRoute ?? AppRoutes.gallery,
      revision: value.revision + 1,
    );
  }

  void openEmptyApp({GoRouter? fallbackRouter}) {
    if (kReleaseMode) return;
    value = DemoDataState(
      enabled: false,
      initialRoute: AppRoutes.home,
      revision: value.revision + 1,
    );
    if (!_rootMounted) {
      fallbackRouter?.go(AppRoutes.home);
    }
  }

  /// Restores default startup state for tests.
  void resetForTest({bool enabled = kDebugMode}) {
    value = DemoDataState(enabled: enabled);
  }
}

/// Debug/profile root wrapper that applies [productionOverrides] underneath
/// [demoOverrides] depending on [DemoDataController].
class DemoRootScope extends StatefulWidget {
  const DemoRootScope({
    super.key,
    this.bootstrapResult,
    this.settingsLoader = loadProductionBootSettings,
  });

  final AppBootstrapResult? bootstrapResult;

  /// Read each time real data is switched on, like a release cold start.
  final BootstrapSettingsLoader settingsLoader;

  @override
  State<DemoRootScope> createState() => _DemoRootScopeState();
}

class _DemoRootScopeState extends State<DemoRootScope> {
  DemoDataState? _renderedState;
  bool _switching = false;
  AppBootstrapResult? _bootstrapResult;

  @override
  void initState() {
    super.initState();
    DemoDataController.instance._rootMounted = true;
    _bootstrapResult = widget.bootstrapResult;
    _renderedState = DemoDataController.instance.value;
    DemoDataController.instance.addListener(_onDemoStateChanged);
  }

  @override
  void dispose() {
    DemoDataController.instance.removeListener(_onDemoStateChanged);
    DemoDataController.instance._rootMounted = false;
    super.dispose();
  }

  Future<void> _onDemoStateChanged() async {
    final DemoDataState next = DemoDataController.instance.value;
    final AppBootstrapResult? base = widget.bootstrapResult;
    final bool closeFirst =
        base != null && DatabaseOpener.hasActiveOrClosingProductionDb;
    final bool readSettings = base != null && !next.enabled;
    bool superseded() =>
        !mounted ||
        DemoDataController.instance.value.revision != next.revision;

    if (closeFirst || readSettings) {
      // Wait for the frame that unmounts the old ProviderScope: its disposal
      // saves pending edits and schedules the DB close awaited below.
      if (mounted) setState(() => _switching = true);
      await WidgetsBinding.instance.endOfFrame;
      await DatabaseOpener.closeActiveProduction();
      if (superseded()) return;
    }
    AppBootstrapResult? result = base;
    if (readSettings) {
      result = base.withBootSettings(
        await readBootSettings(widget.settingsLoader),
      );
      if (superseded()) return;
    }
    if (!mounted) return;
    setState(() {
      _switching = false;
      _bootstrapResult = result;
      _renderedState = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (kReleaseMode) {
      return const ProviderScope(child: DocScannerApp());
    }
    if (_switching || _renderedState == null) {
      return const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox.expand(),
      );
    }
    final DemoDataState state = _renderedState!;
    final List<Override> overrides = <Override>[
      if (_bootstrapResult != null)
        ...productionOverrides(_bootstrapResult!),
      if (state.enabled) ...<Override>[
        libraryUseDemoModeProvider.overrideWithValue(true),
        ...demoOverrides(),
      ],
      if (state.initialRoute != null)
        initialLocationOverrideProvider.overrideWithValue(
          state.initialRoute,
        ),
    ];
    return ProviderScope(
      key: ValueKey<String>('demo_${state.enabled}_${state.revision}'),
      overrides: overrides,
      child: const DocScannerApp(),
    );
  }
}
