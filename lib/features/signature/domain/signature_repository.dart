import 'saved_signature.dart';

/// Contract for loading saved signatures (in-memory for UI phase).
abstract class SignatureRepository {
  List<SavedSignature> loadInitial();
}

/// Production empty [SignatureRepository].
class EmptySignatureRepository implements SignatureRepository {
  const EmptySignatureRepository();

  @override
  List<SavedSignature> loadInitial() => const <SavedSignature>[];
}
