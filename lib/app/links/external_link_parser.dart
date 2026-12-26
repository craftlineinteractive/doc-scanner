import '../routes.dart';
import 'external_link.dart';
import 'external_link_policy.dart';

const String kExternalLinkScheme = 'docscanner';

/// Longest link that is looked at.
const int kMaxExternalLinkLength = 512;

final RegExp _controlCharacters = RegExp(r'[\x00-\x20\x7F-\x9F]');
final RegExp _segment = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
final RegExp _pageNumber = RegExp(r'^[0-9]{1,3}$');
final String _folderPrefix = AppRoutes.folderDetailPath('');

/// Checks [raw] and turns it into something the app may open.
///
/// Accepts `docscanner:///settings` and `docscanner://settings`. Everything
/// not listed in [kExternalLinkPolicies] is refused, and parameters the target
/// does not use are dropped.
ExternalLink parseExternalLink(String raw) {
  if (raw.length > kMaxExternalLinkLength ||
      raw.contains(_controlCharacters) ||
      raw.contains(r'\')) {
    return const LinkInvalid();
  }
  // Checked before parsing, because Uri resolves `..` silently. No allowed
  // path contains a dot or an escape.
  final String rawPath = raw.split(RegExp('[?#]')).first;
  if (rawPath.contains('.') || rawPath.contains('%')) {
    return const LinkInvalid();
  }
  final Uri? uri = Uri.tryParse(raw);
  if (uri == null ||
      uri.scheme != kExternalLinkScheme ||
      !uri.hasAuthority ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort) {
    return const LinkInvalid();
  }

  final List<String> segments = <String>[
    if (uri.host.isNotEmpty) uri.host,
    ...uri.pathSegments,
  ];
  if (segments.isNotEmpty && segments.last.isEmpty) segments.removeLast();
  if (segments.isEmpty) return const LinkToHome();
  if (!segments.every(_segment.hasMatch)) return const LinkInvalid();

  final String path = '/${segments.join('/')}';
  final bool isFolder = segments.length == 2 && path.startsWith(_folderPrefix);
  final String route = isFolder ? AppRoutes.folderDetail : path;
  final ExternalLinkPolicy? policy = kExternalLinkPolicies[route];
  if (policy == null) return const LinkInvalid();

  return switch (policy.action) {
    ExternalLinkAction.open => LinkToScreen(route),
    ExternalLinkAction.instead => LinkToScreen(policy.route!),
    ExternalLinkAction.home => LinkToHome(allowed: route == AppRoutes.home),
    ExternalLinkAction.folder => LinkToFolder(segments.last),
    ExternalLinkAction.document => _document(uri, policy.route ?? route),
  };
}

ExternalLink _document(Uri uri, String route) {
  final Map<String, List<String>> query;
  try {
    query = uri.queryParametersAll;
  } on FormatException {
    return const LinkInvalid();
  } on ArgumentError {
    return const LinkInvalid();
  }
  final List<String> ids = query['id'] ?? const <String>[];
  if (ids.length != 1 || !_segment.hasMatch(ids.single)) {
    return const LinkInvalid();
  }
  int page = 0;
  if (route == AppRoutes.savedViewer) {
    final List<String> pages = query['page'] ?? const <String>['0'];
    if (pages.length != 1 || !_pageNumber.hasMatch(pages.single)) {
      return const LinkInvalid();
    }
    page = int.parse(pages.single);
  }
  return LinkToDocument(route, ids.single, page: page);
}
