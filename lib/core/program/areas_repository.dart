import 'package:supabase_flutter/supabase_flutter.dart';

import '../storage/local_store.dart';
import 'area.dart';

/// The 10 areas rarely change: serve from cache instantly, refresh in the
/// background. Shared by Today (which steppers to show), Week and Roadmap.
abstract interface class AreasRepository {
  /// Cached areas sorted by `sort` (empty on very first run).
  List<Area> cached();

  /// Fetches from Supabase, updates the cache, returns the fresh list.
  /// Falls back to the cache when offline.
  Future<List<Area>> refresh();
}

class SupabaseAreasRepository implements AreasRepository {
  SupabaseAreasRepository(this._client, this._store);

  final SupabaseClient _client;
  final LocalStore _store;
  static const _box = 'areas';

  @override
  List<Area> cached() =>
      _store.values(_box).map(Area.fromJson).toList()..sort((a, b) => a.sort.compareTo(b.sort));

  @override
  Future<List<Area>> refresh() async {
    try {
      final rows = await _client.from('areas').select().order('sort');
      final areas = rows.map(Area.fromJson).toList();
      await _store.clear(_box);
      await _store.putAll(_box, {for (final a in areas) a.id: a.toJson()});
      return areas;
    } catch (_) {
      return cached();
    }
  }
}
