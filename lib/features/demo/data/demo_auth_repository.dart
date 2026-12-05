import '../../auth/domain/auth_repository.dart';

/// Always "signed in" as a fake user, without any server. Sign-out is a
/// no-op on purpose: the demo has nowhere to go.
class DemoAuthRepository implements AuthRepository {
  /// Obviously fake, and never sent anywhere (sync is off in demo mode).
  static const demoUserId = '00000000-0000-4000-8000-00000000de30';

  @override
  bool get isSignedIn => true;

  @override
  String? get userId => demoUserId;

  @override
  Stream<bool> get signedInChanges => const Stream.empty();

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
  }) async => SignUpResult.signedIn;

  @override
  Future<void> signOut() async {}
}
