import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/legal_document.dart';
import 'privacy_policy_draft.dart';
import 'terms_of_use_draft.dart';

abstract class LegalRepository {
  LegalDocument privacyPolicy();
  LegalDocument termsOfUse();
}

class MockLegalRepository implements LegalRepository {
  const MockLegalRepository();

  @override
  LegalDocument privacyPolicy() => kPrivacyPolicyDraft;

  @override
  LegalDocument termsOfUse() => kTermsOfUseDraft;
}

final legalRepositoryProvider = Provider<LegalRepository>((Ref ref) {
  return const MockLegalRepository();
});
