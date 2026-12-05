import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/strings_ar.dart';
import '../../../core/storage/local_store.dart';
import '../domain/app_lock_policy.dart';
import '../domain/biometric_gate.dart';

class AppLockState extends Equatable {
  const AppLockState({
    required this.enabled,
    required this.locked,
    this.authenticating = false,
  });

  /// The user's choice (Settings toggle).
  final bool enabled;

  /// The lock screen covers the app.
  final bool locked;

  /// The system prompt is up (don't open a second one).
  final bool authenticating;

  AppLockState copyWith({bool? enabled, bool? locked, bool? authenticating}) =>
      AppLockState(
        enabled: enabled ?? this.enabled,
        locked: locked ?? this.locked,
        authenticating: authenticating ?? this.authenticating,
      );

  @override
  List<Object?> get props => [enabled, locked, authenticating];
}

/// Optional biometric app lock (A10). One instance for the whole app: the
/// lock overlay and the Settings toggle share it.
///
/// Locked from the very first frame when enabled (read synchronously from
/// the cache), so the content never flashes before the prompt. If the
/// device turns out to have no biometrics / screen lock, it unlocks itself
/// silently ([start]): a lock without a key would lock the owner out.
class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit(this._store, this._gate, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(AppLockState(enabled: _read(_store), locked: _read(_store)));

  final LocalStore _store;
  final BiometricGate _gate;
  final DateTime Function() _now;
  DateTime? _backgroundedAt;

  /// In `meta` (survives sign-out like the onboarding flag): it is a
  /// choice about this phone, not about the account.
  static const _box = 'meta';
  static const _key = 'app_lock';

  static bool _read(LocalStore store) => store.get(_box, _key)?['v'] == true;

  /// Cold start: ask right away if locked.
  Future<void> start() async {
    if (!state.locked) return;
    if (!await _gate.isAvailable()) {
      emit(state.copyWith(locked: false));
      return;
    }
    await unlock();
  }

  Future<void> unlock() async {
    if (state.authenticating || !state.locked) return;
    emit(state.copyWith(authenticating: true));
    final ok = await _gate.authenticate(SettingsStrings.appLockReason);
    if (!isClosed) emit(state.copyWith(authenticating: false, locked: !ok));
  }

  void onBackground() {
    // The system prompt itself can pause the activity (PIN fallback):
    // that must not count as "left the app".
    if (state.authenticating) return;
    _backgroundedAt = _now();
  }

  Future<void> onResume() async {
    // Re-read: a sign-out / account deletion may have wiped the choice.
    final enabled = _read(_store);
    final lock = AppLockPolicy.lockOnResume(
      enabled: enabled,
      backgroundedAt: _backgroundedAt,
      now: _now(),
    );
    _backgroundedAt = null;
    emit(state.copyWith(enabled: enabled, locked: state.locked || lock));
    if (lock) await start();
  }

  /// The Settings toggle. Turning it on asks for the fingerprint once
  /// (proves the lock works before relying on it). Returns false when the
  /// device has no biometrics / screen lock, so the UI can say so.
  Future<bool> setEnabled({required bool on}) async {
    if (on) {
      if (!await _gate.isAvailable()) return false;
      if (!await _gate.authenticate(SettingsStrings.appLockConfirmReason)) {
        return true;
      }
    }
    await _store.put(_box, _key, {'v': on});
    if (!isClosed) emit(state.copyWith(enabled: on));
    return true;
  }
}
