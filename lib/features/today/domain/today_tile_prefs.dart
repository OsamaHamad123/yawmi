import 'package:equatable/equatable.dart';

import '../../../core/storage/local_store.dart';

/// The habit tiles a user can show / hide on Today (custom habits and the
/// Ramadan tarawih tile have their own switches).
enum TodayTileKind { quran, outreach, gym, wakeSleep, focus, english }

/// How one tile decides to show.
enum TileVisibility {
  /// The app decides: focus/English when their area is active (phase),
  /// one of wake/sleep by time of day, Quran and gym always.
  auto,

  /// Always on Today, whatever the phase / time (wake and sleep both).
  always,

  /// Never on Today (still loggable from the (+) sheet).
  hidden,
}

/// Per-tile visibility on Today (UX audit wave B). Device-only (LocalStore
/// `settings` box), like `NotificationPrefs`: a phone layout choice, not
/// something the Friday review reads.
class TodayTilePrefs extends Equatable {
  const TodayTilePrefs([this.byKind = const {}]);

  /// Missing kinds are [TileVisibility.auto].
  final Map<TodayTileKind, TileVisibility> byKind;

  static String keyOf(TodayTileKind k) => 'today.tile.${k.name}';

  TileVisibility of(TodayTileKind k) => byKind[k] ?? TileVisibility.auto;

  /// Whether [k] shows, given what [TileVisibility.auto] would decide.
  bool shows(TodayTileKind k, {required bool auto}) => switch (of(k)) {
    TileVisibility.auto => auto,
    TileVisibility.always => true,
    TileVisibility.hidden => false,
  };

  TodayTilePrefs withKind(TodayTileKind k, TileVisibility v) => TodayTilePrefs({...byKind, k: v});

  /// Unknown / missing values fall back to [TileVisibility.auto].
  factory TodayTilePrefs.fromStore(LocalStore store) => TodayTilePrefs({
    for (final k in TodayTileKind.values)
      k: ?TileVisibility.values.asNameMap()[store.getString(keyOf(k))],
  });

  Future<void> saveTo(LocalStore store) async {
    for (final k in TodayTileKind.values) {
      await store.setString(keyOf(k), of(k).name);
    }
  }

  @override
  List<Object?> get props => [for (final k in TodayTileKind.values) of(k)];
}
