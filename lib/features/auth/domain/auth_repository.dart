/// Result of a sign-up: either signed in, or the server wants email confirmation.
enum SignUpResult { signedIn, needsConfirmation }

/// Email + password auth (single user).
abstract interface class AuthRepository {
  bool get isSignedIn;
  String? get userId;

  /// Emits whenever the session appears or disappears.
  Stream<bool> get signedInChanges;

  Future<void> signIn({required String email, required String password});
  Future<SignUpResult> signUp({required String email, required String password});
  Future<void> signOut();
}
