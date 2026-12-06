import '../prayer/prayer_method.dart';
import 'digits.dart';

/// Prayer place / method, the "مسافر؟" prompt and the day boundary (WS5).
abstract final class PrayerStrings {
  // Method
  static const methodTitle = 'طريقة الحساب';
  static const methodHint = 'اختار الجهة المعتمدة ببلدك. الافتراضي الهيئة المصرية.';
  static String methodName(PrayerMethod m) => switch (m) {
    PrayerMethod.egyptian => 'الهيئة المصرية',
    PrayerMethod.ummAlQura => 'أم القرى (مكة)',
    PrayerMethod.muslimWorldLeague => 'رابطة العالم الإسلامي',
    PrayerMethod.dubai => 'دبي',
    PrayerMethod.kuwait => 'الكويت',
    PrayerMethod.qatar => 'قطر',
    PrayerMethod.karachi => 'جامعة كراتشي',
    PrayerMethod.turkey => 'الشؤون الدينية التركية',
    PrayerMethod.northAmerica => 'أمريكا الشمالية (ISNA)',
  };

  // City picker
  static const cityTitle = 'المدينة';
  static const searchHint = 'دوّر على مدينة';
  static const noMatch = 'ما لقينا هالمدينة. جرّب إحداثيات خاصة.';
  static const customRow = 'إحداثيات خاصة';
  static const customRowSub = 'خط العرض والطول لمكانك';
  static const gpsNote = 'تحديد الموقع بالـ GPS لسا مش متاح، اكتب الإحداثيات من الخريطة.';

  // Custom coordinates sheet
  static const customTitle = 'مكانك بالإحداثيات';
  static const labelField = 'اسم المكان';
  static const labelHint = 'مثلاً: البيت';
  static const latField = 'خط العرض (lat)';
  static const lngField = 'خط الطول (lng)';
  static const latHint = '30.0444';
  static const lngHint = '31.2357';
  static const labelInvalid = 'اكتب اسم قصير (لحد ٣٠ حرف)';
  static const latInvalid = 'رقم بين -٩٠ و ٩٠';
  static const lngInvalid = 'رقم بين -١٨٠ و ١٨٠';
  static const save = 'حفظ';
  static const customFallbackName = 'مكاني';

  // Travel prompt
  static const travelTitle = 'مسافر؟';
  static String travelBody(String city) =>
      'توقيت جوالك صار غير توقيت $city. نحسب مواقيت الصلاة على مكانك الجديد؟';
  static String switchTo(String city) => 'حوّل لـ $city';
  static const pickCity = 'اختار المدينة';
  static const keep = 'لا، خليها';
  static String switched(String city) => 'صارت المواقيت على $city';

  // Day boundary
  static const boundaryTitle = 'يبدأ يومي الساعة';
  static const boundaryHint = 'قبلها بيتحسب السهر والنوم على اليوم اللي فات.';
  static String hour(int h) => '${arNum(h)}:٠٠ ص';
}
