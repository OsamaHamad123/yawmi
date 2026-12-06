import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The phone's time zone and zone offsets (for the "مسافر؟" prompt).
abstract interface class ZoneInfo {
  /// IANA id of the phone's zone, or null when the platform can't tell.
  Future<String?> deviceZone();

  /// UTC offset of [zone] at [now], or null for an unknown zone.
  Duration? offsetOf(String zone, DateTime now);
}

/// flutter_timezone (already used by the notifications) + the bundled
/// tz database.
class SystemZoneInfo implements ZoneInfo {
  const SystemZoneInfo();

  @override
  Future<String?> deviceZone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      debugPrint('Device zone unavailable: $e');
      return null;
    }
  }

  @override
  Duration? offsetOf(String zone, DateTime now) {
    try {
      if (!tz.timeZoneDatabase.isInitialized) tzdata.initializeTimeZones();
      final location = tz.getLocation(zone);
      return location.timeZone(now.millisecondsSinceEpoch).offset;
    } catch (_) {
      return null;
    }
  }
}
