import 'package:get_it/get_it.dart';

import 'data/local_auth_gate.dart';
import 'domain/biometric_gate.dart';
import 'presentation/app_lock_cubit.dart';

/// Registers the optional biometric app lock. The cubit is a singleton:
/// the app-wide lock overlay and the Settings toggle share its state.
void registerAppLockFeature(GetIt sl) {
  sl
    ..registerLazySingleton<BiometricGate>(LocalAuthGate.new)
    ..registerLazySingleton<AppLockCubit>(() => AppLockCubit(sl(), sl()));
}
