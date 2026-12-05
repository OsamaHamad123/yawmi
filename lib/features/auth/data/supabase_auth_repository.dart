import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  Stream<bool> get signedInChanges =>
      _client.auth.onAuthStateChange.map((s) => s.session != null).distinct();

  @override
  Future<void> signIn({required String email, required String password}) =>
      _client.auth.signInWithPassword(email: email, password: password);

  @override
  Future<SignUpResult> signUp({required String email, required String password}) async {
    final res = await _client.auth.signUp(email: email, password: password);
    return res.session != null ? SignUpResult.signedIn : SignUpResult.needsConfirmation;
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
