abstract final class SavedEmailLimits {
  static const int maxSavedEmails = 10;
  static const int maxEmailLength = 254;
}

class SavedEmail {
  const SavedEmail({
    required this.id,
    required this.address,
    this.isDefault = false,
  });

  final String id;
  final String address;
  final bool isDefault;

  SavedEmail copyWith({String? id, String? address, bool? isDefault}) {
    return SavedEmail(
      id: id ?? this.id,
      address: address ?? this.address,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

abstract class SavedEmailsRepository {
  List<SavedEmail> loadInitial();
}

/// Production empty [SavedEmailsRepository].
class InMemorySavedEmailsRepository implements SavedEmailsRepository {
  const InMemorySavedEmailsRepository();

  @override
  List<SavedEmail> loadInitial() => const <SavedEmail>[];
}

class EmailValidationResult {
  const EmailValidationResult.valid(this.normalized) : error = null;
  const EmailValidationResult.invalid(this.error) : normalized = '';

  final String normalized;
  final String? error;

  bool get isValid => error == null;
}

final RegExp _emailPattern = RegExp(
  r'^[a-z0-9.!#$%&*+/=?^_`{|}~-]+@[a-z0-9-]+(\.[a-z0-9-]+)+$',
);

/// Validates and normalizes an email address.
EmailValidationResult validateEmail(String raw) {
  final String normalized = raw.trim().toLowerCase();
  if (normalized.isEmpty) {
    return const EmailValidationResult.invalid('Enter an email address');
  }
  if (normalized.length > SavedEmailLimits.maxEmailLength) {
    return const EmailValidationResult.invalid('Email is too long');
  }
  if (normalized.contains(' ') ||
      normalized.contains('..') ||
      !_emailPattern.hasMatch(normalized)) {
    return const EmailValidationResult.invalid('Enter a valid email address');
  }
  final List<String> parts = normalized.split('@');
  if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
    return const EmailValidationResult.invalid('Enter a valid email address');
  }
  final String tld = parts[1].split('.').last;
  if (tld.length < 2) {
    return const EmailValidationResult.invalid('Enter a valid email address');
  }
  return EmailValidationResult.valid(normalized);
}

class SavedEmailsMutationResult {
  const SavedEmailsMutationResult.success(this.items) : error = null;
  const SavedEmailsMutationResult.failure(this.error) : items = null;

  final List<SavedEmail>? items;
  final String? error;

  bool get isValid => error == null && items != null;
}

SavedEmailsMutationResult addSavedEmail(
  List<SavedEmail> current,
  String rawAddress,
  String nextId,
) {
  if (current.length >= SavedEmailLimits.maxSavedEmails) {
    return const SavedEmailsMutationResult.failure(
      'You can save up to 10 addresses',
    );
  }
  final EmailValidationResult val = validateEmail(rawAddress);
  if (!val.isValid) {
    return SavedEmailsMutationResult.failure(val.error);
  }
  for (final SavedEmail e in current) {
    if (e.address.toLowerCase() == val.normalized) {
      return const SavedEmailsMutationResult.failure(
        'This address is already saved',
      );
    }
  }
  final bool makeDefault = current.isEmpty;
  return SavedEmailsMutationResult.success(<SavedEmail>[
    ...current,
    SavedEmail(id: nextId, address: val.normalized, isDefault: makeDefault),
  ]);
}

List<SavedEmail> deleteSavedEmail(List<SavedEmail> current, String id) {
  final List<SavedEmail> remaining = current
      .where((SavedEmail e) => e.id != id)
      .toList();
  if (remaining.isNotEmpty && !remaining.any((SavedEmail e) => e.isDefault)) {
    remaining[0] = remaining[0].copyWith(isDefault: true);
  }
  return remaining;
}

List<SavedEmail> makeDefaultSavedEmail(List<SavedEmail> current, String id) {
  return current
      .map((SavedEmail e) => e.copyWith(isDefault: e.id == id))
      .toList();
}
