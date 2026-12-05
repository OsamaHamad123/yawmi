import 'digits.dart';

/// Arabic strings for the stats feature.
abstract final class StatsStrings {
  static const title = 'الإحصائيات';

  static const days7 = '٧ أيام';
  static const days30 = '٣٠ يوم';
  static const noData = 'لسا ما في بيانات كفاية. سجّل يومك وارجع شوف';

  // Tiles
  static const prayers = 'الصلوات';
  static const quran = 'القرآن';
  static String quranAvg(String v) => 'معدل ${arNum(v)} صفحة باليوم';
  static String pages(int n) => '${arNum(n)} صفحة';
  static const gym = 'الجيم';
  static String times(int n) => '${arNum(n)} مرات';
  static const focus = 'جلسات تركيز';
  static const english = 'إنجليزي';
  static String minutes(int n) => '${arNum(n)} دقيقة';

  // Prayers names
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';

  // Sleep chart
  static const sleepChart = 'النوم والصحيان';
  static const sleepLegend = 'نمت';
  static const wakeLegend = 'صحيت';
  static const noSleepData = 'ما في أوقات نوم مسجّلة';

  // Streaks
  static const streaks = 'السلاسل';
  static const prayerStreak = 'أيام كل الصلوات';
  static const quranStreak = 'أيام القرآن';
  static const gymThisWeek = 'جيم هالأسبوع';
  static String daysCount(int n) => '${arNum(n)} يوم';
}
