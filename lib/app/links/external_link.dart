/// A checked link from another app. Holds no text from the link except an id
/// that passed the format check.
sealed class ExternalLink {
  const ExternalLink();

  /// Safe to log: never contains the link, an id or a parameter.
  String get kind;
}

/// Opens a screen that takes no parameters.
class LinkToScreen extends ExternalLink {
  const LinkToScreen(this.route);
  final String route;

  @override
  String get kind => 'screen';
}

/// Opens a document that still has to be looked up.
class LinkToDocument extends ExternalLink {
  const LinkToDocument(this.route, this.id, {this.page = 0});
  final String route;
  final String id;
  final int page;

  @override
  String get kind => 'document';
}

/// Opens a folder that still has to be looked up.
class LinkToFolder extends ExternalLink {
  const LinkToFolder(this.id);
  final String id;

  @override
  String get kind => 'folder';
}

/// A known route that ends at Home, because it was asked for or because links
/// may not open it.
class LinkToHome extends ExternalLink {
  const LinkToHome({this.allowed = true});
  final bool allowed;

  @override
  String get kind => allowed ? 'home' : 'notAllowed';
}

/// Malformed, unknown or hostile.
class LinkInvalid extends ExternalLink {
  const LinkInvalid();

  @override
  String get kind => 'invalid';
}
