import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/auth/presentation/auth_cubit.dart';

class _Auth extends Mock implements AuthRepository {}

void main() {
  late _Auth auth;

  setUp(() => auth = _Auth());

  blocTest<AuthCubit, AuthFormState>(
    'valid credentials sign in (never sign up)',
    build: () {
      when(
        () => auth.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async {});
      return AuthCubit(auth);
    },
    act: (c) => c.submit(email: ' me@x.io ', password: 'secret1'),
    expect: () => const [AuthFormState(submitting: true), AuthFormState()],
    verify: (_) {
      verify(() => auth.signIn(email: 'me@x.io', password: 'secret1')).called(1);
      verifyNever(
        () => auth.signUp(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    },
  );

  blocTest<AuthCubit, AuthFormState>(
    'local validation before any network call',
    build: () => AuthCubit(auth),
    act: (c) async {
      await c.submit(email: 'nope', password: 'secret1');
      await c.submit(email: 'me@x.io', password: '123');
    },
    expect: () => const [
      AuthFormState(error: S.invalidEmail),
      AuthFormState(error: S.shortPassword),
    ],
  );

  blocTest<AuthCubit, AuthFormState>(
    'network failure → no-connection message, not raw text',
    build: () {
      when(
        () => auth.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(Exception('SocketException: host lookup'));
      return AuthCubit(auth);
    },
    act: (c) => c.submit(email: 'me@x.io', password: 'secret1'),
    expect: () => const [AuthFormState(submitting: true), AuthFormState(error: S.noConnection)],
  );

  group('error mapping', () {
    String map(AuthException e) => AuthCubit.messageFor(e);

    test('signup_disabled → friendly message', () {
      expect(
        map(const AuthException('Signups not allowed for this instance', code: 'signup_disabled')),
        S.signupDisabled,
      );
      expect(map(const AuthException('Signups not allowed for this instance')), S.signupDisabled);
    });

    test('known codes', () {
      expect(map(const AuthException('x', code: 'invalid_credentials')), S.wrongCredentials);
      expect(map(const AuthException('Invalid login credentials')), S.wrongCredentials);
      expect(map(const AuthException('x', code: 'email_not_confirmed')), S.checkEmail);
      expect(map(const AuthException('x', statusCode: '429')), S.tooManyTries);
      expect(map(AuthRetryableFetchException()), S.noConnection);
      expect(map(const AuthException('weird')), S.genericError);
    });
  });
}
