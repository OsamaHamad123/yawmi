import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_cities.dart';

/// "مسافر؟": the phone's clock runs in another zone than the saved city.
class TravelSuggestion extends Equatable {
  const TravelSuggestion({required this.city, required this.deviceZone, required this.candidates});

  /// The saved prayer city.
  final PrayerCity city;

  /// The phone's IANA zone ("Asia/Dubai").
  final String deviceZone;

  /// List cities in [deviceZone] (may be empty: then the user picks).
  final List<PrayerCity> candidates;

  /// What "لا، خليها" remembers: the same trip never asks twice, a new
  /// one (another zone or another city) does.
  String get key => TravelCheck.keyOf(city, deviceZone);

  @override
  List<Object?> get props => [city, deviceZone, candidates];
}

/// Pure rule behind the prompt (unit-tested).
abstract final class TravelCheck {
  static String keyOf(PrayerCity city, String zone) => '${city.id}|$zone';

  /// A suggestion when [deviceZone] keeps a different clock than [city]'s
  /// zone right now. Zone names alone aren't enough ("Asia/Gaza" and
  /// "Asia/Hebron" show the same time), so the UTC offsets decide.
  /// [offsetOf] returns null for a zone it doesn't know: no prompt then.
  static TravelSuggestion? check({
    required PrayerCity city,
    required String? deviceZone,
    required DateTime now,
    required Duration? Function(String zone, DateTime now) offsetOf,
    String? dismissed,
  }) {
    if (deviceZone == null || deviceZone.isEmpty || deviceZone == city.zone) return null;
    final here = offsetOf(deviceZone, now);
    final there = offsetOf(city.zone, now);
    if (here == null || there == null || here == there) return null;
    if (dismissed == keyOf(city, deviceZone)) return null;
    return TravelSuggestion(
      city: city,
      deviceZone: deviceZone,
      candidates: PrayerCities.inZone(deviceZone),
    );
  }
}
