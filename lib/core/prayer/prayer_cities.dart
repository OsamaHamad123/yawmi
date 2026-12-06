import 'package:equatable/equatable.dart';

/// A place prayer times are computed for: a city from [PrayerCities.all]
/// or the user's own coordinates ([PrayerCity.custom]).
///
/// Persisted as [id] in `profiles.city` (synced, read by the Friday review).
/// A custom place encodes itself into that id
/// (`custom:<lat>,<lng>;<zone>;<label>`), so it travels through every
/// existing `city` path (Today, the notification planner, the background
/// isolate, the home widget) without a schema change.
class PrayerCity extends Equatable {
  const PrayerCity(this.id, this.nameAr, this.lat, this.lng, this.zone);

  /// Own coordinates. [zone] is an IANA id (the phone's zone when saved).
  factory PrayerCity.custom({
    required double lat,
    required double lng,
    required String zone,
    required String label,
  }) {
    final name = cleanLabel(label) ?? '';
    final id = '$customPrefix${_coord(lat)},${_coord(lng)};$zone;$name';
    return PrayerCity(id, name, lat, lng, zone);
  }

  final String id;
  final String nameAr;
  final double lat;
  final double lng;

  /// IANA time zone of the place ("Africa/Cairo"): the "مسافر؟" prompt
  /// compares it with the phone's zone.
  final String zone;

  static const customPrefix = 'custom:';
  static const maxLabelLength = 30;

  bool get isCustom => id.startsWith(customPrefix);

  /// Parses an id written by [PrayerCity.custom]; null when malformed.
  static PrayerCity? parseCustom(String id) {
    if (!id.startsWith(customPrefix)) return null;
    final parts = id.substring(customPrefix.length).split(';');
    if (parts.length < 3) return null;
    final coords = parts[0].split(',');
    if (coords.length != 2) return null;
    final lat = double.tryParse(coords[0]);
    final lng = double.tryParse(coords[1]);
    if (lat == null || lng == null || !validLat(lat) || !validLng(lng)) return null;
    final zone = parts[1];
    if (zone.isEmpty) return null;
    return PrayerCity(id, parts.sublist(2).join(';'), lat, lng, zone);
  }

  static bool validLat(double v) => v >= -90 && v <= 90;
  static bool validLng(double v) => v >= -180 && v <= 180;

  /// Trimmed label without the separator, or null when empty / too long.
  static String? cleanLabel(String raw) {
    final t = raw.replaceAll(';', ' ').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty || t.length > maxLabelLength) return null;
    return t;
  }

  // 4 decimals = ~11 m: plenty for prayer times, short in the profile row.
  static String _coord(double v) => v.toStringAsFixed(4);

  @override
  List<Object?> get props => [id];
}

/// The cities offered in Settings and onboarding: Egypt first (the
/// default), then the Arab capitals and big cities, with real coordinates
/// and IANA zones. Never change an existing [PrayerCity.id]: it is what
/// `profiles.city` stores.
abstract final class PrayerCities {
  static const cairo = PrayerCity('Cairo', 'القاهرة', 30.0444, 31.2357, _eg);

  static const _eg = 'Africa/Cairo';

  static const all = <PrayerCity>[
    // Egypt
    cairo,
    PrayerCity('Giza', 'الجيزة', 30.0131, 31.2089, _eg),
    PrayerCity('Alexandria', 'الإسكندرية', 31.2001, 29.9187, _eg),
    PrayerCity('Mansoura', 'المنصورة', 31.0409, 31.3785, _eg),
    PrayerCity('Tanta', 'طنطا', 30.7865, 31.0004, _eg),
    PrayerCity('Zagazig', 'الزقازيق', 30.5877, 31.5020, _eg),
    PrayerCity('Ismailia', 'الإسماعيلية', 30.5965, 32.2715, _eg),
    PrayerCity('PortSaid', 'بورسعيد', 31.2653, 32.3019, _eg),
    PrayerCity('Suez', 'السويس', 29.9668, 32.5498, _eg),
    PrayerCity('Faiyum', 'الفيوم', 29.3084, 30.8428, _eg),
    PrayerCity('Minya', 'المنيا', 28.1099, 30.7503, _eg),
    PrayerCity('Asyut', 'أسيوط', 27.1783, 31.1859, _eg),
    PrayerCity('Sohag', 'سوهاج', 26.5591, 31.6957, _eg),
    PrayerCity('Luxor', 'الأقصر', 25.6872, 32.6396, _eg),
    PrayerCity('Aswan', 'أسوان', 24.0889, 32.8998, _eg),
    PrayerCity('Hurghada', 'الغردقة', 27.2579, 33.8116, _eg),
    PrayerCity('SharmElSheikh', 'شرم الشيخ', 27.9158, 34.3300, _eg),
    // Levant
    PrayerCity('Amman', 'عمّان', 31.9539, 35.9106, 'Asia/Amman'),
    PrayerCity('Irbid', 'إربد', 32.5556, 35.8500, 'Asia/Amman'),
    PrayerCity('Zarqa', 'الزرقاء', 32.0728, 36.0880, 'Asia/Amman'),
    PrayerCity('Gaza', 'غزة', 31.5017, 34.4668, 'Asia/Gaza'),
    PrayerCity('Jerusalem', 'القدس', 31.7683, 35.2137, 'Asia/Hebron'),
    PrayerCity('Ramallah', 'رام الله', 31.9038, 35.2034, 'Asia/Hebron'),
    PrayerCity('Hebron', 'الخليل', 31.5326, 35.0998, 'Asia/Hebron'),
    PrayerCity('Nablus', 'نابلس', 32.2211, 35.2544, 'Asia/Hebron'),
    PrayerCity('Damascus', 'دمشق', 33.5138, 36.2765, 'Asia/Damascus'),
    PrayerCity('Aleppo', 'حلب', 36.2021, 37.1343, 'Asia/Damascus'),
    PrayerCity('Homs', 'حمص', 34.7324, 36.7137, 'Asia/Damascus'),
    PrayerCity('Beirut', 'بيروت', 33.8938, 35.5018, 'Asia/Beirut'),
    PrayerCity('TripoliLB', 'طرابلس (لبنان)', 34.4367, 35.8497, 'Asia/Beirut'),
    PrayerCity('Baghdad', 'بغداد', 33.3152, 44.3661, 'Asia/Baghdad'),
    PrayerCity('Basra', 'البصرة', 30.5085, 47.7804, 'Asia/Baghdad'),
    PrayerCity('Erbil', 'أربيل', 36.1911, 44.0091, 'Asia/Baghdad'),
    // Gulf + Yemen
    PrayerCity('Riyadh', 'الرياض', 24.7136, 46.6753, 'Asia/Riyadh'),
    PrayerCity('Makkah', 'مكة المكرمة', 21.3891, 39.8579, 'Asia/Riyadh'),
    PrayerCity('Madinah', 'المدينة المنورة', 24.5247, 39.5692, 'Asia/Riyadh'),
    PrayerCity('Jeddah', 'جدة', 21.4858, 39.1925, 'Asia/Riyadh'),
    PrayerCity('Dammam', 'الدمام', 26.4207, 50.0888, 'Asia/Riyadh'),
    PrayerCity('Dubai', 'دبي', 25.2048, 55.2708, 'Asia/Dubai'),
    PrayerCity('AbuDhabi', 'أبوظبي', 24.4539, 54.3773, 'Asia/Dubai'),
    PrayerCity('Sharjah', 'الشارقة', 25.3463, 55.4209, 'Asia/Dubai'),
    PrayerCity('Kuwait', 'الكويت', 29.3759, 47.9774, 'Asia/Kuwait'),
    PrayerCity('Doha', 'الدوحة', 25.2854, 51.5310, 'Asia/Qatar'),
    PrayerCity('Manama', 'المنامة', 26.2285, 50.5860, 'Asia/Bahrain'),
    PrayerCity('Muscat', 'مسقط', 23.5880, 58.3829, 'Asia/Muscat'),
    PrayerCity('Sanaa', 'صنعاء', 15.3694, 44.1910, 'Asia/Aden'),
    PrayerCity('Aden', 'عدن', 12.7855, 45.0187, 'Asia/Aden'),
    // North Africa
    PrayerCity('Khartoum', 'الخرطوم', 15.5007, 32.5599, 'Africa/Khartoum'),
    PrayerCity('Tripoli', 'طرابلس (ليبيا)', 32.8872, 13.1913, 'Africa/Tripoli'),
    PrayerCity('Benghazi', 'بنغازي', 32.1167, 20.0667, 'Africa/Tripoli'),
    PrayerCity('Tunis', 'تونس', 36.8065, 10.1815, 'Africa/Tunis'),
    PrayerCity('Algiers', 'الجزائر', 36.7538, 3.0588, 'Africa/Algiers'),
    PrayerCity('Casablanca', 'الدار البيضاء', 33.5731, -7.5898, 'Africa/Casablanca'),
    PrayerCity('Rabat', 'الرباط', 34.0209, -6.8416, 'Africa/Casablanca'),
    PrayerCity('Nouakchott', 'نواكشوط', 18.0735, -15.9582, 'Africa/Nouakchott'),
    // Beyond
    PrayerCity('Istanbul', 'إسطنبول', 41.0082, 28.9784, 'Europe/Istanbul'),
  ];

  /// The short list onboarding offers (the full list is in Settings).
  static final popular = <PrayerCity>[
    for (final id in const [
      'Cairo', 'Giza', 'Alexandria', 'Mansoura', 'Tanta', 'Asyut', //
      'Luxor', 'Aswan', 'Amman', 'Gaza', 'Riyadh', 'Dubai',
    ])
      byId(id),
  ];

  /// The city [id] names (a list city or a custom place); Cairo when
  /// unknown or malformed.
  static PrayerCity byId(String? id) {
    if (id == null) return cairo;
    if (id.startsWith(PrayerCity.customPrefix)) return PrayerCity.parseCustom(id) ?? cairo;
    return all.firstWhere((c) => c.id == id, orElse: () => cairo);
  }

  /// List cities in [zone] (for the "مسافر؟" suggestion).
  static List<PrayerCity> inZone(String zone) => [
    for (final c in all)
      if (c.zone == zone) c,
  ];
}
