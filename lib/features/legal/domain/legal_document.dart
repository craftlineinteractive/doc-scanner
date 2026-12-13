/// Flip to `true` only after a qualified lawyer reviews and finalises both drafts.
const bool kLegalTextIsFinal = false;

/// A single section inside a [LegalDocument].
class LegalSection {
  const LegalSection({
    required this.heading,
    this.paragraphs = const <String>[],
    this.bullets = const <String>[],
  });

  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;
}

/// Structured legal document (Privacy Policy or Terms of Use).
class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.lastUpdatedLabel,
    required this.sections,
  });

  final String title;
  final String lastUpdatedLabel;
  final List<LegalSection> sections;
}
