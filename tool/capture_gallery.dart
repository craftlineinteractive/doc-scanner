import 'dart:io';

/// Captures screenshots for UI Gallery entries from a connected Android emulator
/// into `build/ui_audit/<group>/<idx>_<slug>.png` (gitignored).
///
/// Usage:
///   dart run tool/capture_gallery.dart
///   dart run tool/capture_gallery.dart --group=36_local_backup_import_export
Future<void> main(List<String> args) async {
  String? groupFilter;
  String device = 'emulator-5554';
  int delayMs = 700;

  for (final String arg in args) {
    if (arg.startsWith('--group=')) {
      groupFilter = arg.substring('--group='.length);
    } else if (arg.startsWith('--device=')) {
      device = arg.substring('--device='.length);
    } else if (arg.startsWith('--delay=')) {
      delayMs = int.tryParse(arg.substring('--delay='.length)) ?? delayMs;
    }
  }

  final String routesSrc = File('lib/app/routes.dart').readAsStringSync();
  final Map<String, String> routeMap = <String, String>{
    for (final RegExpMatch m in RegExp(
      r"static const String (\w+)\s*=\s*'([^']+)';",
    ).allMatches(routesSrc))
      m.group(1)!: m.group(2)!,
  };

  final String gallerySrc =
      File('lib/dev/ui_gallery/gallery_entries.dart').readAsStringSync();
  final RegExp entryRegex = RegExp(
    r"GalleryEntry\(\s*group:\s*'([^']+)',\s*title:\s*'((?:\\'|[^'])+)',[\s\S]*?route:\s*([^,\n]+),",
  );

  final List<({String group, String title, String route})> entries =
      <({String group, String title, String route})>[];
  for (final RegExpMatch m in entryRegex.allMatches(gallerySrc)) {
    final String group = m.group(1)!;
    if (groupFilter != null && group != groupFilter) continue;
    final String title = m.group(2)!.replaceAll(r"\'", "'");
    String rawRoute = m.group(3)!.trim();
    rawRoute = _resolveRouteExpr(rawRoute, routeMap);
    entries.add((group: group, title: title, route: rawRoute));
  }

  stdout.writeln(
    'Capturing ${entries.length} gallery entries to build/ui_audit/ ...',
  );
  int count = 0;
  for (final ({String group, String title, String route}) item in entries) {
    count++;
    final Directory outDir = Directory('build/ui_audit/${item.group}');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final String slug = item.title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final String fileName =
        '${count.toString().padLeft(3, '0')}_$slug.png';
    final File outFile = File('${outDir.path}/$fileName');

    final String deepUri = 'docscanner://${item.route}';
    await Process.run('adb', <String>[
      '-s',
      device,
      'shell',
      'am',
      'start',
      '-W',
      '-a',
      'android.intent.action.VIEW',
      '-d',
      "'$deepUri'",
    ]);
    await Future<void>.delayed(Duration(milliseconds: delayMs));
    final ProcessResult cap = await Process.run(
      'adb',
      <String>['-s', device, 'exec-out', 'screencap', '-p'],
      stdoutEncoding: null,
    );
    if (cap.exitCode == 0 && cap.stdout is List<int>) {
      outFile.writeAsBytesSync(cap.stdout as List<int>);
    }
    if (count % 20 == 0 || count == entries.length) {
      stdout.writeln('Captured $count/${entries.length}: ${outFile.path}');
    }
  }
  stdout.writeln('Done. Screenshots saved under build/ui_audit/.');
}

String _resolveRouteExpr(String expr, Map<String, String> routeMap) {
  if (expr.startsWith('AppRoutes.')) {
    final String key = expr.substring('AppRoutes.'.length);
    return routeMap[key] ?? expr;
  }
  if (expr.startsWith("'") && expr.endsWith("'")) {
    String inner = expr.substring(1, expr.length - 1);
    inner = inner.replaceAllMapped(
      RegExp(r'\$\{AppRoutes\.(\w+)\}'),
      (Match m) => routeMap[m.group(1)!] ?? m.group(0)!,
    );
    return inner.replaceAllMapped(
      RegExp(r"AppRoutes\.folderDetailPath\('([^']+)'\)"),
      (Match m) => '/folders/${m.group(1)}',
    );
  }
  if (expr.startsWith("AppRoutes.folderDetailPath(")) {
    final Match? m = RegExp(r"'([^']+)'").firstMatch(expr);
    if (m != null) return '/folders/${m.group(1)}';
  }
  return expr;
}
