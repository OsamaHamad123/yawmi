import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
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
      final items = rows.map(RoadmapItem.fromJson).toList()..sort(_compare);
      await _store.clear(_itemsBox);
      await _store.putAll(_itemsBox, {for (final i in items) i.id: i.toJson()});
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
      if (_sync.pendingCount > 0) return cachedProgress();
      final rows = await _client.from('item_progress').select().eq('user_id', uid);
      await _store.clear(_progressBox);
      await _store.putAll(_progressBox, {
        for (final r in rows) r['item_id'] as String: {'status': r['status']},
      });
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
