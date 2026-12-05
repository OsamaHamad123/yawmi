import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/sync/cache_merge.dart';
import '../../../core/sync/sync_queue.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/item_status.dart';
import '../domain/roadmap_item.dart';
import '../domain/roadmap_repository.dart';

class SupabaseRoadmapRepository implements RoadmapRepository {
  SupabaseRoadmapRepository(this._client, this._store, this._sync, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final SyncQueue _sync;
  final AuthRepository _auth;
  static const _itemsBox = 'roadmap';
  static const _progressBox = 'progress';
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get progressChanges => _changes.stream;

  @override
  List<RoadmapItem> cachedItems() =>
      _store.values(_itemsBox).map(RoadmapItem.fromJson).toList()..sort(_compare);

  @override
  Future<List<RoadmapItem>> refreshItems() async {
    try {
      final rows = await _client.from('roadmap_items').select();
      // Zero rows almost always means "not allowed to read" (RLS allowlist,
      // session not ready), not "the plan was deleted": keep the cache.
      if (rows.isEmpty) return cachedItems();
      final items = rows.map(RoadmapItem.fromJson).toList()..sort(_compare);
      // putAll first, then drop stale keys: never an empty box in between.
      await _store.putAll(_itemsBox, {for (final i in items) i.id: i.toJson()});
      final fresh = {for (final i in items) i.id};
      for (final k in _store.keys(_itemsBox).where((k) => !fresh.contains(k)).toList()) {
        await _store.delete(_itemsBox, k);
      }
      return items;
    } catch (_) {
      return cachedItems();
    }
  }

  @override
  Map<String, ItemStatus> cachedProgress() => {
    for (final e in _store.entries(_progressBox).entries)
      e.key: ItemStatus.parse(e.value['status'] as String?),
  };

  @override
  Future<Map<String, ItemStatus>> refreshProgress() async {
    final uid = _auth.userId;
    if (uid == null) return cachedProgress();
    try {
      // Push pending local changes first, otherwise the server copy would
      // overwrite a status the user just tapped while offline.
      await _sync.flush();
      final cachedBefore = _store.keys(_progressBox).toList();
      final rows = await _client.from('item_progress').select().eq('user_id', uid);
      // Per-item pending check, and putAll-then-delete (it was
      // clear-then-putAll, which lost a tap landing in between).
      final merge = mergeServerSlice(
        server: {
          for (final r in rows) r['item_id'] as String: {'status': r['status']},
        },
        cachedBefore: cachedBefore,
        pending: _sync.pendingValues('item_progress', 'item_id'),
      );
      await _store.putAll(_progressBox, merge.put);
      for (final id in merge.delete) {
        await _store.delete(_progressBox, id);
      }
      _changes.add(null);
      return cachedProgress();
    } catch (_) {
      return cachedProgress();
    }
  }

  @override
  Future<void> setStatus(String itemId, ItemStatus status) async {
    await _store.put(_progressBox, itemId, {'status': status.name});
    _changes.add(null);
    final uid = _auth.userId;
    if (uid == null) return;
    await _sync.upsert('item_progress', {
      'user_id': uid,
      'item_id': itemId,
      'status': status.name,
    }, onConflict: 'user_id,item_id');
  }

  static int _compare(RoadmapItem a, RoadmapItem b) {
    final byArea = a.areaId.compareTo(b.areaId);
    if (byArea != 0) return byArea;
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final byPeriod = (a.period ?? 0).compareTo(b.period ?? 0);
    if (byPeriod != 0) return byPeriod;
    return a.sort.compareTo(b.sort);
  }
}
