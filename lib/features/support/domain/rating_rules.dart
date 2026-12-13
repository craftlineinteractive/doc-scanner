/// Determines whether the automatic rating prompt may be shown.
bool shouldPromptForRating({
  required int scanCount,
  required int daysSinceInstall,
  required int? lastPromptDaysAgo,
  required int promptCount,
  required bool hasRated,
}) {
  if (hasRated) return false;
  if (scanCount < 5) return false;
  if (daysSinceInstall < 3) return false;
  if (promptCount >= 3) return false;
  if (lastPromptDaysAgo != null && lastPromptDaysAgo < 60) return false;
  return true;
}

/// Share sheet text including [storeUrl].
String buildShareText(String storeUrl) {
  return 'I scan documents with Doc Scanner. Try it: $storeUrl';
}
