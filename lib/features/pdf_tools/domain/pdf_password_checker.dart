/// Abstraction for verifying PDF passwords (swappable in logic phase).
abstract class PdfPasswordChecker {
  bool matches(String sourceId, String password);
}

/// Mock implementation accepting `"demo1234"` for the encrypted mock PDF only.
class MockPdfPasswordChecker implements PdfPasswordChecker {
  const MockPdfPasswordChecker();

  @override
  bool matches(String sourceId, String password) {
    if (password.isEmpty) return false;
    return sourceId == 'pdf_bank' && password == 'demo1234';
  }
}
