/// Discrete strength levels for PDF protection passwords.
enum PasswordStrengthLevel {
  empty(''),
  weak('Weak'),
  good('Good'),
  strong('Strong');

  const PasswordStrengthLevel(this.label);
  final String label;
}

/// Evaluation result pairing a [PasswordStrengthLevel] with a 0..1 progress score.
class PasswordStrengthResult {
  const PasswordStrengthResult({required this.level, required this.score});

  final PasswordStrengthLevel level;
  final double score;
}

const Set<String> _commonWeakPasswords = <String>{
  'password',
  '12345678',
  'qwerty123',
  '123456',
  '123456789',
  'admin123',
};

/// Evaluates [password] against length, character classes, and common password rules.
PasswordStrengthResult evaluatePasswordStrength(String password) {
  if (password.isEmpty) {
    return const PasswordStrengthResult(
      level: PasswordStrengthLevel.empty,
      score: 0.0,
    );
  }

  if (_commonWeakPasswords.contains(password.toLowerCase())) {
    return const PasswordStrengthResult(
      level: PasswordStrengthLevel.weak,
      score: 0.25,
    );
  }

  int classes = 0;
  if (RegExp(r'[a-z]').hasMatch(password)) classes++;
  if (RegExp(r'[A-Z]').hasMatch(password)) classes++;
  if (RegExp(r'[0-9]').hasMatch(password)) classes++;
  if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) classes++;

  if (password.length < 8 || classes <= 1) {
    return const PasswordStrengthResult(
      level: PasswordStrengthLevel.weak,
      score: 0.30,
    );
  }

  if (password.length >= 10 && classes >= 3) {
    return const PasswordStrengthResult(
      level: PasswordStrengthLevel.strong,
      score: 1.0,
    );
  }

  return const PasswordStrengthResult(
    level: PasswordStrengthLevel.good,
    score: 0.65,
  );
}
