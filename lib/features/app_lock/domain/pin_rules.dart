class PinValidationResult {
  const PinValidationResult.valid() : error = null;
  const PinValidationResult.invalid(this.error);

  final String? error;

  bool get isValid => error == null;
}

const Set<String> _commonPins = <String>{
  '1212',
  '2580',
  '1122',
  '6969',
  '1004',
  '2000',
  '4200',
  '1010',
  '0101',
};

final RegExp _digitsOnly = RegExp(r'^\d+$');

bool _isAllSame(String pin) {
  final int first = pin.codeUnitAt(0);
  for (int i = 1; i < pin.length; i++) {
    if (pin.codeUnitAt(i) != first) return false;
  }
  return true;
}

bool _isStraightRun(String pin) {
  bool asc = true;
  bool desc = true;
  for (int i = 1; i < pin.length; i++) {
    final int diff = pin.codeUnitAt(i) - pin.codeUnitAt(i - 1);
    if (diff != 1) asc = false;
    if (diff != -1) desc = false;
  }
  return asc || desc;
}

/// Validates a 4–6 digit PIN against format and guessability rules.
PinValidationResult validatePin(String pin) {
  if (pin.length < 4 || pin.length > 6 || !_digitsOnly.hasMatch(pin)) {
    return const PinValidationResult.invalid('Use 4 to 6 digits');
  }
  if (_isAllSame(pin) || _isStraightRun(pin) || _commonPins.contains(pin)) {
    return const PinValidationResult.invalid('That PIN is too easy to guess');
  }
  return const PinValidationResult.valid();
}

/// Constant-time style string comparison (examines every character without early return).
bool constantTimeEquals(String a, String b) {
  final int maxLen = a.length > b.length ? a.length : b.length;
  int diff = a.length ^ b.length;
  for (int i = 0; i < maxLen; i++) {
    final int ca = i < a.length ? a.codeUnitAt(i) : 0;
    final int cb = i < b.length ? b.codeUnitAt(i) : 0;
    diff |= ca ^ cb;
  }
  return diff == 0;
}
