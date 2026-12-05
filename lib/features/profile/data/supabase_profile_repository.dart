import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/program/program_calendar.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/sync/sync_queue.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, this._store, this._sync);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  static const _box = 'profile';
  static const _key = 'me';

  String get _uid => _client.auth.currentUser?.id ?? '';

  @override
  Profile current() {
    final json = _store.get(_box, _key);
    if (json != null) return Profile.fromJson(json);
    return Profile(userId: _uid, programStart: ProgramCalendar.defaultStart);
  }

  @override
  Future<Profile> refresh() async {
    try {
      final row = await _client.from('profiles').select().eq('user_id', _uid).maybeSingle();
      if (row == null) return current();
      final profile = Profile.fromJson(row);
      await _store.put(_box, _key, profile.toJson());
      return profile;
    } catch (_) {
      return current();
    }
  }

  @override
  Future<Profile> update(Profile input) async {
    // Weeks run Sunday→Saturday (Claude writes week_start = Sunday), so a
    // non-Sunday pick is snapped to its Sunday before it is stored.
    final profile = input.copyWith(
      programStart: ProgramCalendar.sundayOnOrBefore(input.programStart),
    );
    await _store.put(_box, _key, profile.toJson());
    await _sync.upsert('profiles', profile.toJson(), onConflict: 'user_id');
    return profile;
  }
}
