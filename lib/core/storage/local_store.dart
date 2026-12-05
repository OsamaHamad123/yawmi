import 'dart:async';
import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Tiny offline cache on top of Hive: every box stores JSON strings.
///
/// Why JSON strings instead of Hive TypeAdapters? Our models already have
/// `toJson/fromJson` (for Supabase), so reusing them means zero adapters,
/// zero extra codegen, and the cache format equals the server format.
class LocalStore {
  /// Every box is opened once at startup so reads are synchronous
  /// (that is what makes Today open in < 1s from cache).
  static const boxes = <String>[
    'profile',
    'areas',
    'roadmap',
    'progress',
    'tasks',
    'reviews',
    'days',
    'expenses',
    'income',
    // Money v2.1 (receivables, subscriptions): see money_plan_repository.
    'receivables',
    'recurring_expenses',
    'settings',
    'sync_queue',
    'sync_dead_letters',
    'sync_parked',
    'meta',
  ];

  final Map<String, Box<String>> _open = {};

  Future<void> init() async {
    await Hive.initFlutter('yawmi');
    for (final name in boxes) {
      _open[name] = await Hive.openBox<String>(name);
    }
  }

  /// For tests: use an in-memory directory.
  Future<void> initForTest(String path) async {
    Hive.init(path);
    for (final name in boxes) {
      _open[name] = await Hive.openBox<String>(name);
    }
  }

  Box<String> _box(String name) {
    final box = _open[name];
    if (box == null) {
      throw StateError('Box "$name" is not opened. Add it to LocalStore.boxes.');
    }
    return box;
  }

  Map<String, dynamic>? get(String box, String key) {
    final raw = _box(box).get(key);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  /// Keys only (no JSON decoding): cheap counts and existence checks.
  Iterable<String> keys(String box) => _box(box).keys.map((k) => k.toString());

  List<Map<String, dynamic>> values(String box) =>
      _box(box).values.map((raw) => jsonDecode(raw) as Map<String, dynamic>).toList();

  Map<String, Map<String, dynamic>> entries(String box) {
    final b = _box(box);
    return {for (final k in b.keys) k.toString(): jsonDecode(b.get(k)!) as Map<String, dynamic>};
  }

  /// Fires (no payload) on every put/delete/clear in any of [boxNames]:
  /// optimistic writes, server pulls merged into the cache, undo restores
  /// and the sign-out wipe all go through Hive, so this is the one place
  /// that sees them all. Bursty (a pull of 100 rows = 100 events): listeners
  /// should debounce. Boxes that are not opened (test subclasses) are skipped.
  Stream<void> watch(Iterable<String> boxNames) {
    final subs = <StreamSubscription<BoxEvent>>[];
    late final StreamController<void> out;
    out = StreamController<void>.broadcast(
      onListen: () {
        for (final name in boxNames) {
          final box = _open[name];
          if (box != null) subs.add(box.watch().listen((_) => out.add(null)));
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );
    return out.stream;
  }

  Future<void> put(String box, String key, Map<String, dynamic> value) =>
      _box(box).put(key, jsonEncode(value));

  Future<void> putAll(String box, Map<String, Map<String, dynamic>> items) =>
      _box(box).putAll(items.map((k, v) => MapEntry(k, jsonEncode(v))));

  Future<void> delete(String box, String key) => _box(box).delete(key);

  Future<void> clear(String box) => _box(box).clear();

  /// Wipes everything except the boxes in [keep] (used on sign-out, which
  /// keeps unsent writes: see [syncBoxes]).
  Future<void> clearAll({Set<String> keep = const {}}) async {
    for (final e in _open.entries) {
      if (!keep.contains(e.key)) await e.value.clear();
    }
  }

  /// Boxes that must survive sign-out: writes not yet on the server (and
  /// the counter that orders them). Each queued op remembers its user, so
  /// another account signing in never sends them.
  static const syncBoxes = {'sync_queue', 'sync_dead_letters', 'sync_parked', 'meta'};

  // Small typed helpers for scalar settings stored in the `settings` box.
  String? getString(String key) => get('settings', key)?['v'] as String?;
  Future<void> setString(String key, String value) => put('settings', key, {'v': value});
  bool? getBool(String key) => get('settings', key)?['v'] as bool?;
  Future<void> setBool(String key, {required bool value}) => put('settings', key, {'v': value});
  int? getInt(String key) => get('settings', key)?['v'] as int?;
  Future<void> setInt(String key, int value) => put('settings', key, {'v': value});
}
