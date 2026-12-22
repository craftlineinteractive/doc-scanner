import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import '../app/app.dart';
import '../app/app_router.dart';
import '../app/bootstrap.dart';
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
  const DemoRootScope({super.key, this.bootstrapResult});

  final AppBootstrapResult? bootstrapResult;

  @override
  State<DemoRootScope> createState() => _DemoRootScopeState();
}

class _DemoRootScopeState extends State<DemoRootScope> {
  DemoDataState? _renderedState;
  bool _waitingDbClose = false;

  @override
  void initState() {
    super.initState();
    DemoDataController.instance._rootMounted = true;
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
    if (widget.bootstrapResult == null ||
        !DatabaseOpener.hasActiveOrClosingProductionDb) {
      if (mounted) {
        setState(() {
          _waitingDbClose = false;
          _renderedState = next;
        });
      }
      return;
    }

    // Unmount the active ProviderScope first so ref.onDispose schedules DB
    // closure, then wait for SQLite shutdown before mounting the next scope.
    if (mounted) {
      setState(() => _waitingDbClose = true);
    }
    await Future<void>.delayed(Duration.zero);
    await DatabaseOpener.closeActiveProduction();
    if (!mounted) return;
    if (DemoDataController.instance.value.revision == next.revision) {
      setState(() {
        _waitingDbClose = false;
        _renderedState = next;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kReleaseMode) {
      return const ProviderScope(child: DocScannerApp());
    }
    if (_waitingDbClose || _renderedState == null) {
      return const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox.expand(),
      );
    }
    final DemoDataState state = _renderedState!;
    final List<Override> overrides = <Override>[
      if (widget.bootstrapResult != null)
        ...productionOverrides(widget.bootstrapResult!),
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
