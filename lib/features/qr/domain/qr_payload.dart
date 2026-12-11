/// Maximum raw payload length retained by [parseQrPayload].
const int kMaxQrPayloadLength = 4000;

/// Security modes supported by Wi-Fi QR payloads.
enum WifiSecurity {
  wpa('WPA/WPA2'),
  wep('WEP'),
  open('Open');

  const WifiSecurity(this.label);
  final String label;
}

/// Parsed representation of a scanned or generated QR code payload.
sealed class QrPayload {
  const QrPayload({required this.raw, this.isTruncated = false});

  final String raw;
  final bool isTruncated;

  String get typeLabel;
  String get displayTitle;
}

/// HTTP/HTTPS website link payload.
class UrlPayload extends QrPayload {
  const UrlPayload({
    required super.raw,
    super.isTruncated,
    required this.url,
    required this.isSecure,
  });

  final String url;
  final bool isSecure;

  @override
  String get typeLabel => 'Website';

  @override
  String get displayTitle {
    final Uri? uri = Uri.tryParse(url);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host;
    }
    return url;
  }
}

/// Wi-Fi network credentials payload.
class WifiPayload extends QrPayload {
  const WifiPayload({
    required super.raw,
    super.isTruncated,
    required this.ssid,
    required this.password,
    required this.security,
    this.hidden = false,
  });

  final String ssid;
  final String password;
  final WifiSecurity security;
  final bool hidden;

  @override
  String get typeLabel => 'Wi-Fi network';

  @override
  String get displayTitle => ssid;
}

/// vCard contact card payload.
class ContactPayload extends QrPayload {
  const ContactPayload({
    required super.raw,
    super.isTruncated,
    required this.name,
    this.phones = const <String>[],
    this.emails = const <String>[],
    this.organisation,
  });

  final String name;
  final List<String> phones;
  final List<String> emails;
  final String? organisation;

  @override
  String get typeLabel => 'Contact';

  @override
  String get displayTitle => name;
}

/// Plain text fallback payload.
class TextPayload extends QrPayload {
  const TextPayload({
    required super.raw,
    super.isTruncated,
    required this.text,
  });

  final String text;

  @override
  String get typeLabel => 'Text';

  @override
  String get displayTitle => text;
}

/// Parses [input] safely into a typed [QrPayload], never throwing.
QrPayload parseQrPayload(String input) {
  final bool isTruncated = input.length > kMaxQrPayloadLength;
  final String raw = isTruncated
      ? input.substring(0, kMaxQrPayloadLength)
      : input;
  final String trimmed = raw.trim();

  if (trimmed.isEmpty) {
    return TextPayload(raw: raw, isTruncated: isTruncated, text: '');
  }

  final WifiPayload? wifi = _tryParseWifi(
    trimmed,
    raw: raw,
    isTruncated: isTruncated,
  );
  if (wifi != null) return wifi;

  final ContactPayload? contact = _tryParseVCard(
    trimmed,
    raw: raw,
    isTruncated: isTruncated,
  );
  if (contact != null) return contact;

  final UrlPayload? url = _tryParseUrl(
    trimmed,
    raw: raw,
    isTruncated: isTruncated,
  );
  if (url != null) return url;

  return TextPayload(raw: raw, isTruncated: isTruncated, text: trimmed);
}

WifiPayload? _tryParseWifi(
  String trimmed, {
  required String raw,
  required bool isTruncated,
}) {
  if (!trimmed.toUpperCase().startsWith('WIFI:')) return null;
  final String body = trimmed.substring(5);
  final Map<String, String> fields = <String, String>{};

  final StringBuffer token = StringBuffer();
  String? currentKey;
  bool escaping = false;

  void commitField() {
    final String? key = currentKey;
    if (key != null) {
      fields[key.toUpperCase()] = token.toString();
    }
    currentKey = null;
    token.clear();
  }

  for (int i = 0; i < body.length; i++) {
    final String ch = body[i];
    if (escaping) {
      token.write(ch);
      escaping = false;
      continue;
    }
    if (ch == r'\') {
      escaping = true;
      continue;
    }
    if (currentKey == null && ch == ':') {
      currentKey = token.toString().trim();
      token.clear();
      continue;
    }
    if (ch == ';') {
      commitField();
      continue;
    }
    token.write(ch);
  }
  commitField();

  final String ssid = (fields['S'] ?? '').trim();
  if (ssid.isEmpty) return null;

  final String typeRaw = (fields['T'] ?? '').trim().toUpperCase();
  final WifiSecurity security;
  if (typeRaw == 'WEP') {
    security = WifiSecurity.wep;
  } else if (typeRaw == 'NOPASS' || typeRaw.isEmpty) {
    security = WifiSecurity.open;
  } else {
    security = WifiSecurity.wpa;
  }

  final String password = security == WifiSecurity.open
      ? ''
      : (fields['P'] ?? '');
  final bool hidden = (fields['H'] ?? '').trim().toLowerCase() == 'true';

  return WifiPayload(
    raw: raw,
    isTruncated: isTruncated,
    ssid: ssid,
    password: password,
    security: security,
    hidden: hidden,
  );
}

ContactPayload? _tryParseVCard(
  String trimmed, {
  required String raw,
  required bool isTruncated,
}) {
  final String upper = trimmed.toUpperCase();
  if (!upper.contains('BEGIN:VCARD')) return null;

  final List<String> lines = trimmed.split(RegExp(r'\r?\n'));
  String? fullName;
  String? fallbackName;
  final List<String> phones = <String>[];
  final List<String> emails = <String>[];
  String? org;

  for (final String line in lines) {
    final int colonIdx = line.indexOf(':');
    if (colonIdx <= 0) continue;
    final String key = line.substring(0, colonIdx).toUpperCase();
    final String propName = key.split(';').first;
    final String value = line.substring(colonIdx + 1).trim();
    if (value.isEmpty) continue;

    if (propName == 'FN') {
      fullName = value;
    } else if (propName == 'N' && fallbackName == null) {
      final List<String> parts = value
          .split(';')
          .map((String p) => p.trim())
          .where((String p) => p.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        fallbackName = '${parts[1]} ${parts[0]}'.trim();
      } else if (parts.isNotEmpty) {
        fallbackName = parts.first;
      }
    } else if (propName == 'TEL') {
      phones.add(value);
    } else if (propName == 'EMAIL') {
      emails.add(value);
    } else if (propName == 'ORG' && org == null) {
      org = value.split(';').first.trim();
    }
  }

  final String resolvedName = (fullName?.isNotEmpty ?? false)
      ? fullName!
      : ((fallbackName?.isNotEmpty ?? false) ? fallbackName! : 'Unknown Contact');

  return ContactPayload(
    raw: raw,
    isTruncated: isTruncated,
    name: resolvedName,
    phones: phones,
    emails: emails,
    organisation: (org?.isEmpty ?? true) ? null : org,
  );
}

UrlPayload? _tryParseUrl(
  String trimmed, {
  required String raw,
  required bool isTruncated,
}) {
  if (trimmed.contains(RegExp(r'\s'))) return null;
  final String lower = trimmed.toLowerCase();
  final String candidate;
  if (lower.startsWith('http://') || lower.startsWith('https://')) {
    candidate = trimmed;
  } else if (lower.startsWith('www.')) {
    candidate = 'https://$trimmed';
  } else {
    return null;
  }

  final Uri? uri = Uri.tryParse(candidate);
  if (uri == null || uri.host.isEmpty) return null;
  if (!uri.host.contains('.') && uri.host.toLowerCase() != 'localhost') {
    return null;
  }

  return UrlPayload(
    raw: raw,
    isTruncated: isTruncated,
    url: candidate,
    isSecure: uri.scheme.toLowerCase() == 'https',
  );
}
