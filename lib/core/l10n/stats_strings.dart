import 'digits.dart';

/// Arabic plural for a counted noun: ١ مرة · مرتين · ٣ مرات · ١١ مرة.
/// Private on purpose (a shared `plural.dart` may land from another
/// workstream; this avoids a name clash until then).
String _plural(int n, String one, String two, String few) {
  if (n == 2) return two;
  final r = n % 100;
  final word = (r >= 3 && r <= 10) ? few : one;
  return '${arNum(n)} $word';
}

/// Arabic strings for the stats feature.
abstract final class StatsStrings {
  static const title = 'الإحصائيات';

  static const days7 = 'أسبوع';
  static const days30 = '٣٠ يوم';
  static const periodLabel = 'الفترة';

  // Progress segments.
  static const segmentsLabel = 'القسم';
  static const segSummary = 'ملخّص';
  static const segBody = 'الجسم';
  static const segYear = 'السنة';
  static const noData = 'سجّل كم يوم وبتبين الصورة هون';

  // Prayers
  static const prayers = 'الصلاة';
  static String prayedOf(int done, int total) => '${arNum(done)} من ${arNum(total)}';
  static String percent(double v) => '${arNum((v * 100).round())}٪';
  static const prayersEmpty = 'لسا ما في صلوات مسجّلة بهالفترة';
  static String weakest(String name) => 'أكتر وحدة بتفوت: $name';
  static const allPrayersFull = 'كل الصلوات كاملة بهالفترة';
  static const fajr = 'الفجر';
  static const dhuhr = 'الظهر';
  static const asr = 'العصر';
  static const maghrib = 'المغرب';
  static const isha = 'العشاء';

  // Habit cards
  static const quran = 'القرآن';
  static const gym = 'الجيم';
  static const focus = 'التركيز';
  static const english = 'إنجليزي';
  static String quranAvg(String v) => 'معدّل $v باليوم';
  static String gymThisWeek(int n) => 'هالأسبوع: ${n == 0 ? 'لسا' : times(n)}';
  static const quranEmpty = 'لسا ما في قراءة بهالفترة';
  static const gymEmpty = 'لسا ما رحت بهالفترة';
  static const focusEmpty = 'لسا ما في جلسات بهالفترة';
  static const englishEmpty = 'لسا ما في إنجليزي بهالفترة';

  // Sleep chart
  static const sleepChart = 'النوم والصحيان';
  static const sleepLegend = 'نمت';
  static const wakeLegend = 'صحيت';
  static const noSleepData = 'لسا ما في أوقات نوم بهالفترة';
  static String sleepSummary(String sleep, String wake) => 'معدّل النوم $sleep · الصحيان $wake';

  // Habit strength ("never miss twice")
  static const strength = 'قوة العادة';
  static const strengthHint = 'يوم فايت ما بيكسر السلسلة. يومين ورا بعض بيكسروها.';
  static const habitPrayers = 'الخمس صلوات';
  static const habitQuran = 'القرآن';
  static const habitFocus = 'جلسة تركيز';
  static const habitEnglish = 'الإنجليزي';
  static String chain(int n) => n == 0 ? 'بلّش سلسلة جديدة اليوم' : 'السلسلة: ${dayCount(n)}';
  static const missedYesterday = 'فاتك أمس. اليوم رجّعها: ما تفوّت مرتين';
  static String strengthValue(int score) => '${arNum(score)} من ١٠٠';

  // Counted nouns
  static String pages(int n) => _plural(n, 'صفحة', 'صفحتين', 'صفحات');
  static String times(int n) => _plural(n, 'مرة', 'مرتين', 'مرات');
  static String sessions(int n) => _plural(n, 'جلسة', 'جلستين', 'جلسات');
  static String minutes(int n) => _plural(n, 'دقيقة', 'دقيقتين', 'دقايق');
  static String dayCount(int n) => _plural(n, 'يوم', 'يومين', 'أيام');
}
