/// Abstraction for verifying PDF passwords (swappable in logic phase).
abstract class PdfPasswordChecker {
  bool matches(String sourceId, String password);
}

/// Production default [PdfPasswordChecker] with no hard-coded demo passwords.
class InMemoryPdfPasswordChecker implements PdfPasswordChecker {
  InMemoryPdfPasswordChecker({Map<String, String>? initialPasswords})
    : _passwords = Map<String, String>.from(
        initialPasswords ?? const <String, String>{},
      );

  final Map<String, String> _passwords;

  void setPassword(String sourceId, String password) {
    _passwords[sourceId] = password;
  }

  @override
  bool matches(String sourceId, String password) {
    if (password.isEmpty) return false;
    return _passwords[sourceId] == password;
  }
}
