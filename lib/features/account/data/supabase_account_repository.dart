import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account_repository.dart';

/// Calls the `delete_my_account` RPC (migration 20261207000400). Why an RPC
/// and not an Edge Function: see that migration's header.
class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> deleteAccount() async {
    await _client.rpc<void>('delete_my_account');
  }
}
