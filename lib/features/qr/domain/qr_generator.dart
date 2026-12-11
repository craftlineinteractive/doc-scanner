/// QR code types supported by the QR Generator screen.
enum QrGenerateType {
  text('Text'),
  url('URL'),
  wifi('Wi-Fi'),
  contact('Contact');

  const QrGenerateType(this.label);
  final String label;
}

/// Security modes selectable in the Wi-Fi QR generator form.
enum WifiGenSecurity {
  wpa('WPA/WPA2'),
  wep('WEP'),
  open('Open');

  const WifiGenSecurity(this.label);
  final String label;
}

/// Validates plain text QR content (1..1000 non-whitespace characters).
String? validateQrText(String text) {
  final String trimmed = text.trim();
  if (trimmed.isEmpty) return 'Enter text to encode';
  if (trimmed.length > 1000) return 'Text must be 1000 characters or fewer';
  return null;
}

/// Normalises a URL by adding `https://` when no scheme is specified.
String normaliseUrl(String input) {
  final String trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  final String lower = trimmed.toLowerCase();
  if (lower.startsWith('https://')) {
    return 'https://${trimmed.substring(8)}';
  }
  if (lower.startsWith('http://')) {
    return 'http://${trimmed.substring(7)}';
  }
  return 'https://$trimmed';
}

/// Validates a URL for QR generation after optional `https://` normalisation.
String? validateQrUrl(String input) {
  final String trimmed = input.trim();
  if (trimmed.isEmpty) return 'Enter a website URL';
  if (trimmed.contains(RegExp(r'\s'))) return 'URL cannot contain spaces';

  final String normalised = normaliseUrl(trimmed);
  final Uri? uri = Uri.tryParse(normalised);
  if (uri == null ||
      uri.host.isEmpty ||
      (!uri.host.contains('.') && uri.host.toLowerCase() != 'localhost')) {
    return 'Enter a valid URL (e.g. example.com)';
  }
  return null;
}

/// Validates a Wi-Fi SSID (1..32 characters).
String? validateWifiSsid(String ssid) {
  final String trimmed = ssid.trim();
  if (trimmed.isEmpty) return 'Enter network name (SSID)';
  if (trimmed.length > 32) return 'SSID must be 32 characters or fewer';
  return null;
}

/// Validates Wi-Fi password rules based on [security].
String? validateWifiPassword(String password, WifiGenSecurity security) {
  switch (security) {
    case WifiGenSecurity.open:
      return null;
    case WifiGenSecurity.wpa:
      if (password.length < 8 || password.length > 63) {
        return 'WPA password must be 8–63 characters';
      }
      return null;
    case WifiGenSecurity.wep:
      if (password.length != 5 && password.length != 13) {
        return 'WEP password must be 5 or 13 characters';
      }
      return null;
  }
}

/// Validates contact display name.
String? validateContactName(String name) {
  if (name.trim().isEmpty) return 'Enter a contact name';
  return null;
}

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Validates that a contact has a valid phone (6–15 digits) or email.
String? validateContactReachability({String phone = '', String email = ''}) {
  final String p = phone.trim();
  final String e = email.trim();
  if (p.isEmpty && e.isEmpty) {
    return 'Enter a phone number or email address';
  }
  if (p.isNotEmpty) {
    final String digits = p.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 6 || digits.length > 15) {
      return 'Phone number must have 6–15 digits';
    }
  }
  if (e.isNotEmpty && !_emailPattern.hasMatch(e)) {
    return 'Enter a valid email address';
  }
  return null;
}

String _escapeWifiValue(String value) {
  return value
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll(':', r'\:');
}

/// Builds a plain text QR payload string.
String buildTextPayload(String text) => text.trim();

/// Builds a normalised URL QR payload string.
String buildUrlPayload(String url) => normaliseUrl(url);

/// Builds an escaped Wi-Fi QR payload string (`WIFI:T:...;S:...;P:...;H:...;;`).
String buildWifiPayload({
  required String ssid,
  required String password,
  required WifiGenSecurity security,
  bool hidden = false,
}) {
  final String t = switch (security) {
    WifiGenSecurity.wpa => 'WPA',
    WifiGenSecurity.wep => 'WEP',
    WifiGenSecurity.open => 'nopass',
  };
  final String escapedSsid = _escapeWifiValue(ssid.trim());
  final String escapedPass = security == WifiGenSecurity.open
      ? ''
      : _escapeWifiValue(password);
  return 'WIFI:T:$t;S:$escapedSsid;P:$escapedPass;H:${hidden ? 'true' : 'false'};;';
}

/// Builds a vCard 3.0 QR payload string.
String buildContactPayload({
  required String name,
  String phone = '',
  String email = '',
  String organisation = '',
}) {
  final StringBuffer buffer = StringBuffer()
    ..writeln('BEGIN:VCARD')
    ..writeln('VERSION:3.0')
    ..writeln('FN:${name.trim()}');
  if (organisation.trim().isNotEmpty) {
    buffer.writeln('ORG:${organisation.trim()}');
  }
  if (phone.trim().isNotEmpty) {
    buffer.writeln('TEL;TYPE=CELL:${phone.trim()}');
  }
  if (email.trim().isNotEmpty) {
    buffer.writeln('EMAIL:${email.trim()}');
  }
  buffer.write('END:VCARD');
  return buffer.toString();
}
