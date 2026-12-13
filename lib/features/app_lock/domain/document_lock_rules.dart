class DocumentLockCapability {
  const DocumentLockCapability.allowed() : allowed = true, reason = null;
  const DocumentLockCapability.denied(this.reason) : allowed = false;

  final bool allowed;
  final String? reason;
}

/// Checks whether a document can be locked (requires an active PIN).
DocumentLockCapability canLockDocument({required bool hasPin}) {
  if (!hasPin) {
    return const DocumentLockCapability.denied('Set up app lock first');
  }
  return const DocumentLockCapability.allowed();
}

/// Returns true if opening/exporting the document requires PIN verification.
bool requiresUnlock({
  required bool isLocked,
  required bool hasPin,
  required bool isSessionUnlocked,
}) {
  return isLocked && hasPin && !isSessionUnlocked;
}

/// Returns true when the document's page thumbnail may be rendered.
bool thumbnailVisible({
  required bool isLocked,
  required bool hasPin,
  required bool isSessionUnlocked,
}) {
  return !requiresUnlock(
    isLocked: isLocked,
    hasPin: hasPin,
    isSessionUnlocked: isSessionUnlocked,
  );
}

/// Returns true when OCR snippets/content of the document may be shown/matched in search.
bool searchSnippetVisible({
  required bool isLocked,
  required bool hasPin,
  required bool isSessionUnlocked,
}) {
  return !requiresUnlock(
    isLocked: isLocked,
    hasPin: hasPin,
    isSessionUnlocked: isSessionUnlocked,
  );
}
