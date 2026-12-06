import 'package:adhan/adhan.dart';

import '../storage/local_store.dart';

/// The prayer-time calculation methods the user can pick (Settings → الصلاة).
///
/// A curated subset of what the `adhan` package supports: the authorities
/// used across the Arab world, plus the two big international ones. The
/// Egyptian General Authority stays the default. [id] is what we persist,
/// so never rename one.
enum PrayerMethod {
  egyptian('egyptian', CalculationMethod.egyptian),
  ummAlQura('umm_al_qura', CalculationMethod.umm_al_qura),
  muslimWorldLeague('mwl', CalculationMethod.muslim_world_league),
  dubai('dubai', CalculationMethod.dubai),
  kuwait('kuwait', CalculationMethod.kuwait),
  qatar('qatar', CalculationMethod.qatar),
  karachi('karachi', CalculationMethod.karachi),
  turkey('turkey', CalculationMethod.turkey),
  northAmerica('isna', CalculationMethod.north_america);

  const PrayerMethod(this.id, this.adhan);

  final String id;
  final CalculationMethod adhan;

  static const fallback = PrayerMethod.egyptian;

  static PrayerMethod byId(String? id) =>
      values.firstWhere((m) => m.id == id, orElse: () => fallback);
}

/// Device-only prayer settings (LocalStore `settings` box): the method,
/// and which "مسافر؟" prompt was already dismissed. Readable from the
/// background isolate too (it only needs the store).
class PrayerPrefs {
  const PrayerPrefs(this._store);

  final LocalStore _store;

  static const methodKey = 'prayer.method';
  static const travelDismissedKey = 'prayer.travel_dismissed';

  PrayerMethod get method => PrayerMethod.byId(_store.getString(methodKey));

  Future<void> setMethod(PrayerMethod m) => _store.setString(methodKey, m.id);

  /// The `city|zone` pair whose travel prompt the user closed.
  String? get travelDismissed => _store.getString(travelDismissedKey);

  Future<void> dismissTravel(String pair) => _store.setString(travelDismissedKey, pair);
}
