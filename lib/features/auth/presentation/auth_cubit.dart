import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import '../../../core/l10n/strings_ar.dart';
import '../domain/auth_repository.dart';

enum AuthMode { signIn, signUp }

class AuthFormState extends Equatable {
  const AuthFormState({
    this.mode = AuthMode.signIn,
    this.submitting = false,
    this.error,
    this.info,
  });

  final AuthMode mode;
  final bool submitting;
  final String? error;
  final String? info;

  AuthFormState copyWith({AuthMode? mode, bool? submitting, String? error, String? info}) =>
      AuthFormState(
        mode: mode ?? this.mode,
        submitting: submitting ?? this.submitting,
        error: error,
        info: info,
      );

  @override
  List<Object?> get props => [mode, submitting, error, info];
}

/// Drives the sign-in / sign-up form. Navigation after success is handled by
/// the router's auth redirect, not here (the cubit stays UI-agnostic).
class AuthCubit extends Cubit<AuthFormState> {
  AuthCubit(this._repo) : super(const AuthFormState());

  final AuthRepository _repo;

  void toggleMode() => emit(AuthFormState(
        mode: state.mode == AuthMode.signIn ? AuthMode.signUp : AuthMode.signIn,
      ));

  Future<void> submit({required String email, required String password}) async {
    final e = email.trim();
    if (!e.contains('@') || !e.contains('.')) {
      emit(state.copyWith(error: S.invalidEmail));
      return;
    }
    if (password.length < 6) {
      emit(state.copyWith(error: S.shortPassword));
      return;
    }
    emit(state.copyWith(submitting: true));
    try {
      if (state.mode == AuthMode.signIn) {
        await _repo.signIn(email: e, password: password);
        emit(state.copyWith(submitting: false));
      } else {
        final res = await _repo.signUp(email: e, password: password);
        emit(state.copyWith(
          submitting: false,
          mode: res == SignUpResult.needsConfirmation ? AuthMode.signIn : null,
          info: res == SignUpResult.needsConfirmation ? S.checkEmail : null,
        ));
      }
    } on AuthException catch (err) {
      emit(state.copyWith(submitting: false, error: _messageFor(err)));
    } catch (_) {
      // Network failures arrive as ClientException/SocketException: never
      // show raw exception text to the user.
      emit(state.copyWith(submitting: false, error: S.noConnection));
    }
  }

  /// Maps Supabase auth errors to short Arabic messages.
  static String _messageFor(AuthException err) {
    if (err is AuthRetryableFetchException) return S.noConnection;
    final code = err.code ?? '';
    final msg = err.message.toLowerCase();
    if (code == 'invalid_credentials' || msg.contains('invalid login')) {
      return S.wrongCredentials;
    }
    if (code == 'user_already_exists' || msg.contains('already registered')) {
      return S.alreadyRegistered;
    }
    if (code == 'email_not_confirmed') return S.checkEmail;
    if (code == 'over_email_send_rate_limit' || err.statusCode == '429') {
      return S.tooManyTries;
    }
    return S.genericError;
  }
}
