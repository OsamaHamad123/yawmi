import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/prayer/domain/travel_check.dart';

void main() {
  group('PrayerMethod', () {
    test('Egyptian is the default and unknown ids fall back to it', () {
      expect(PrayerTimesService().method, PrayerMethod.egyptian);
      expect(PrayerMethod.byId(null), PrayerMethod.egyptian);
      expect(PrayerMethod.byId('nope'), PrayerMethod.egyptian);
      expect(PrayerMethod.byId('umm_al_qura'), PrayerMethod.ummAlQura);
    });

    test('ids are unique (they are persisted)', () {
      final ids = PrayerMethod.values.map((m) => m.id).toSet();
      expect(ids.length, PrayerMethod.values.length);
    });

    test('the method changes the computed times', () {
      final day = DateTime(2026, 12, 10);
      final egypt = PrayerTimesService().forDate(day);
      var picked = PrayerMethod.ummAlQura;
      final service = PrayerTimesService(method: () => picked);
      final ummAlQura = service.forDate(day);
      // Umm al-Qura: Isha a fixed 90 min after Maghrib.
      expect(ummAlQura[Prayer.isha].difference(ummAlQura[Prayer.maghrib]).inMinutes, 90);
      expect(ummAlQura[Prayer.isha], isNot(egypt[Prayer.isha]));
      // Read on every call: switching back needs no rebuild.
      picked = PrayerMethod.egyptian;
      expect(service.forDate(day), egypt);
    });
  });

  group('PrayerCities', () {
    test('ids are unique and every city has a zone', () {
      final ids = PrayerCities.all.map((c) => c.id).toSet();
      expect(ids.length, PrayerCities.all.length);
      for (final c in PrayerCities.all) {
        expect(c.zone, contains('/'), reason: c.id);
        expect(PrayerCity.validLat(c.lat) && PrayerCity.validLng(c.lng), isTrue, reason: c.id);
      }
    });

    test('the old ids still resolve (profiles.city keeps them)', () {
      for (final id in ['Cairo', 'Giza', 'Alexandria', 'Amman', 'Gaza', 'Riyadh', 'Dubai']) {
        expect(PrayerCities.byId(id).id, id);
      }
      expect(PrayerCities.byId('Atlantis'), PrayerCities.cairo);
      expect(PrayerCities.popular.length, 12);
    });

    test('a custom place round-trips through its id', () {
      final home = PrayerCity.custom(
        lat: 30.123456,
        lng: 31.5,
        zone: 'Africa/Cairo',
        label: ' البيت ; الجديد ',
      );
      expect(home.isCustom, isTrue);
      final back = PrayerCities.byId(home.id);
      expect(back.lat, 30.1235);
      expect(back.lng, 31.5);
      expect(back.zone, 'Africa/Cairo');
      expect(back.nameAr, 'البيت الجديد');
      expect(back, home);
    });

    test('a malformed custom id falls back to Cairo', () {
      expect(PrayerCities.byId('custom:abc'), PrayerCities.cairo);
      expect(PrayerCities.byId('custom:95,31;Africa/Cairo;x'), PrayerCities.cairo);
      expect(PrayerCity.cleanLabel('   '), isNull);
    });
  });

  group('TravelCheck', () {
    const offsets = {
      'Africa/Cairo': Duration(hours: 2),
      'Asia/Dubai': Duration(hours: 4),
      'Asia/Gaza': Duration(hours: 2),
      'Asia/Hebron': Duration(hours: 2),
      'Asia/Tokyo': Duration(hours: 9),
    };
    Duration? offsetOf(String zone, DateTime _) => offsets[zone];
    final now = DateTime(2026, 12, 10, 12);

    TravelSuggestion? check(String? zone, {PrayerCity? city, String? dismissed}) =>
        TravelCheck.check(
          city: city ?? PrayerCities.cairo,
          deviceZone: zone,
          now: now,
          offsetOf: offsetOf,
          dismissed: dismissed,
        );

    test('nothing when the phone keeps the city clock', () {
      expect(check('Africa/Cairo'), isNull);
      expect(check(null), isNull);
      // Different name, same clock.
      expect(check('Asia/Hebron', city: PrayerCities.byId('Gaza')), isNull);
      // Unknown zone: don't guess.
      expect(check('Mars/Base'), isNull);
    });

    test('suggests the cities of the new zone', () {
      final s = check('Asia/Dubai')!;
      expect(s.city, PrayerCities.cairo);
      expect(s.candidates.map((c) => c.id), ['Dubai', 'AbuDhabi', 'Sharjah']);
      expect(check('Asia/Tokyo')!.candidates, isEmpty);
    });

    test('a dismissed trip never asks again, a new one does', () {
      final key = TravelCheck.keyOf(PrayerCities.cairo, 'Asia/Dubai');
      expect(check('Asia/Dubai', dismissed: key), isNull);
      expect(check('Asia/Tokyo', dismissed: key), isNotNull);
    });
  });
}
