import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import '../../../core/l10n/strings_ar.dart';
import '../domain/auth_repository.dart';

class AuthFormState extends Equatable {
  const AuthFormState({this.submitting = false, this.error, this.info});

  final bool submitting;
  final String? error;
  final String? info;

  AuthFormState copyWith({bool? submitting, String? error, String? info}) => AuthFormState(
        submitting: submitting ?? this.submitting,
        error: error,
        info: info,
      );

  @override
  List<Object?> get props => [submitting, error, info];
}

/// Drives the sign-in form. Navigation after success is handled by the
/// router's redirect, not here (the cubit stays UI-agnostic).
///
/// Sign-in only: sign-ups are disabled on the server (`signup_disabled`),
/// so the UI no longer offers "create account". [AuthRepository.signUp]
/// stays for a future invite flow.
class AuthCubit extends Cubit<AuthFormState> {
  AuthCubit(this._repo) : super(const AuthFormState());

  final AuthRepository _repo;

  Future<void> submit({required String email, required String password}) async {
    if (state.submitting) return;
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
      await _repo.signIn(email: e, password: password);
      emit(state.copyWith(submitting: false));
    } on AuthException catch (err) {
      emit(state.copyWith(submitting: false, error: messageFor(err)));
    } catch (_) {
      // Network failures arrive as ClientException/SocketException: never
      // show raw exception text to the user.
      emit(state.copyWith(submitting: false, error: S.noConnection));
    }
  }

  /// Maps Supabase auth errors to short Arabic messages.
  static String messageFor(AuthException err) {
    if (err is AuthRetryableFetchException) return S.noConnection;
    final code = err.code ?? '';
    final msg = err.message.toLowerCase();
    if (code == 'invalid_credentials' || msg.contains('invalid login')) {
      return S.wrongCredentials;
    }
    if (code == 'signup_disabled' || msg.contains('signups not allowed')) {
      return S.signupDisabled;
    }
    if (code == 'user_already_exists' || msg.contains('already registered')) {
      return S.alreadyRegistered;
    }
    if (code == 'email_not_confirmed') return S.checkEmail;
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        err.statusCode == '429') {
      return S.tooManyTries;
    }
    return S.genericError;
  }
}
