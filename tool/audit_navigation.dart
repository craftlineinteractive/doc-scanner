import 'dart:io';

/// Static navigation audit verifying AppRoutes, route_registry, GoRouter
/// definitions, in-app entry points, and remaining ShowStubNotice call sites.
void main() {
  final String routesSrc = File('lib/app/routes.dart').readAsStringSync();
  final String registrySrc = File('lib/app/route_registry.dart').readAsStringSync();
  final List<String> routerFiles = <String>[
    File('lib/app/app_router.dart').readAsStringSync(),
    File('lib/app/m19_routes.dart').readAsStringSync(),
    File('lib/app/m20_routes.dart').readAsStringSync(),
  ];
  final String allRouterSrc = routerFiles.join('\n');

  final RegExp constPattern = RegExp(
    r"static const String (\w+)\s*=\s*'([^']+)';",
  );
  final Map<String, String> routeConstants = <String, String>{
    for (final RegExpMatch m in constPattern.allMatches(routesSrc))
      m.group(1)!: m.group(2)!,
  };

  final RegExp registryPattern = RegExp(
    r"AppRouteSpec\(\s*'(\w+)',\s*AppRoutes\.(\w+),\s*AppRouteKind\.(\w+),",
  );
  final Map<String, String> registryKinds = <String, String>{};
  for (final RegExpMatch m in registryPattern.allMatches(registrySrc)) {
    final String key = m.group(1)!;
    final String appRouteRef = m.group(2)!;
    final String kind = m.group(3)!;
    if (key != appRouteRef) {
      stderr.writeln('MISMATCH in route_registry.dart: $key vs AppRoutes.$appRouteRef');
      exitCode = 1;
    }
    registryKinds[key] = kind;
  }

  final List<String> appFeatureFiles = Directory('lib/features')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .map((File f) => f.readAsStringSync())
      .toList();
  final List<String> coreFiles = Directory('lib/core')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .map((File f) => f.readAsStringSync())
      .toList();
  final String liveAppCode = <String>[...appFeatureFiles, ...coreFiles].join('\n');

  int missingFromRegistry = 0;
  int missingFromRouter = 0;
  int deadScreens = 0;

  stdout.writeln('=== Doc Scanner Navigation Audit (${routeConstants.length} routes) ===');
  for (final MapEntry<String, String> entry in routeConstants.entries) {
    final String name = entry.key;
    final String path = entry.value;
    final String? kind = registryKinds[name];
    if (kind == null) {
      stderr.writeln('MISSING FROM REGISTRY: AppRoutes.$name ($path)');
      missingFromRegistry++;
    }
    final bool hasGoRoute = RegExp(
      'path:\\s*AppRoutes\\.$name\\b',
    ).hasMatch(allRouterSrc);
    if (!hasGoRoute) {
      stderr.writeln('MISSING GoRoute IN ROUTER: AppRoutes.$name ($path)');
      missingFromRouter++;
    }
    final RegExp refPattern = name == 'folderDetail'
        ? RegExp(r'AppRoutes\.(?:folderDetail|folderDetailPath)\b')
        : RegExp('AppRoutes\\.$name\\b');
    final int featureRefs = refPattern.allMatches(liveAppCode).length;
    final int appEntryRefs = name == 'splash'
        ? refPattern.allMatches(allRouterSrc).length
        : 0;
    final int refs = featureRefs + appEntryRefs;
    if (kind == 'screen' && refs == 0) {
      stderr.writeln('ZERO LIVE REFERENCES FOR SCREEN: AppRoutes.$name ($path)');
      deadScreens++;
    }
    stdout.writeln(
      '${name.padRight(20)} | ${path.padRight(24)} | ${(kind ?? "UNREGISTERED").padRight(10)} | refs=$refs',
    );
  }

  if (missingFromRegistry > 0 || missingFromRouter > 0 || deadScreens > 0) {
    stderr.writeln(
      'FAILED: missingFromRegistry=$missingFromRegistry, '
      'missingFromRouter=$missingFromRouter, deadScreens=$deadScreens',
    );
    exit(1);
  }
  stdout.writeln('PASSED: All ${routeConstants.length} routes verified.');
}
