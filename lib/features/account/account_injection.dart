import 'package:get_it/get_it.dart';

import 'data/supabase_account_repository.dart';
import 'domain/account_repository.dart';
import 'presentation/delete_account_cubit.dart';

/// Registers account deletion (Settings → الخصوصية والأمان).
void registerAccountFeature(GetIt sl) {
  sl
    ..registerLazySingleton<AccountRepository>(
      () => SupabaseAccountRepository(sl()),
    )
    ..registerFactory<DeleteAccountCubit>(
      () => DeleteAccountCubit(sl(), sl(), sl(), sl()),
    );
}
