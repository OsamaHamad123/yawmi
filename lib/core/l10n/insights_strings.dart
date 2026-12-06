import 'digits.dart';
import 'week_strings.dart';

/// Arabic strings for the rule-based insights (I5) and the year heatmap
/// (M3). Each insight is one short sentence with one number: it states
/// what the logs show and never blames.
abstract final class InsightsStrings {
  static const title = 'الخلاصة';
  static const notEnough = 'سجّل كم يوم كمان وبتبين الخلاصة هون';

  static String sleepFajr(int fajr, int nights) =>
      'الفجر اتصلى ${WeekStrings.doneOf(fajr, nights)} ${ArCount.days.noun(nights)} نمت فيهم بالهدف';

  static String fajrUp(int now) => 'الفجر صار أسهل: ${WeekStrings.doneOf(now, 7)} آخر أسبوع';
  static String fajrDown(int now, int before) =>
      'الفجر آخر أسبوع ${WeekStrings.doneOf(now, 7)} (الأسبوع اللي قبله ${arNum(before)})';

  static String quranUp(int pages, int more) =>
      'القرآن: ${ArCount.pages(pages)} آخر أسبوع، ${arNum(more)} أكتر من اللي قبله';
  static String quranDown(int pages, int before) =>
      'القرآن: ${ArCount.pages(pages)} آخر أسبوع (الأسبوع اللي قبله ${arNum(before)})';
  static String quranStreak(int days) => 'القرآن ما وقف ${ArCount.days(days)} ورا بعض';

  static String eatingOutUp(int pct) => 'الأكل برّا زاد ${arNum(pct)}٪ عن الأسبوع اللي قبله';
  static String eatingOutDown(int pct) => 'الأكل برّا قلّ ${arNum(pct)}٪ عن الأسبوع اللي قبله';

  static String gymDone(int done, int target) =>
      'الجيم ${WeekStrings.doneOf(done, target)} هالأسبوع: الهدف تمام';
  static String gymLeft(int left, int daysLeft) =>
      'باقي ${ArCount.sessions(left)} جيم لهدف الأسبوع، وقدامك ${ArCount.days(daysLeft)}';

  // M3 year heatmap
  static const heatmapTitle = 'سنة البرنامج';
  static const heatmapHint = 'كل مربع يوم: كل ما غمق، كل ما كان اليوم أكمل.';
  static const heatmapLess = 'أقل';
  static const heatmapMore = 'أكمل';
  static const heatmapTapHint = 'اضغط على يوم لتشوف تفاصيله';
  static const heatmapEmptyDay = 'ما في تسجيل بهاليوم';
  static const heatmapFuture = 'لسا ما إجا';
  static String heatmapPrayers(int n) => 'الصلاة ${WeekStrings.doneOf(n, 5)}';
  static String heatmapQuran(int pages) => 'القرآن ${ArCount.pages(pages)}';
  static const heatmapGym = 'جيم';
  static const heatmapSleepOk = 'نوم بالهدف';
  static String heatmapDay(String weekday, int day, String month) =>
      '$weekday ${arNum(day)} $month';
  static String heatmapSemantics(int loggedDays) =>
      'سنة البرنامج: ${ArCount.days(loggedDays)} مسجّلة';

  // Heatmap a11y: week row, per-week labels, legend.
  static String heatmapWeek(int week, int day, String month) =>
      'أسبوع ${arNum(week)} · من ${arNum(day)} $month';
  static String heatmapWeekSemantics(String week, int logged, {required bool future}) =>
      future ? '$week: $heatmapFuture' : '$week: ${ArCount.days(logged)} مسجّلة من ٧';
  static const heatmapPrevWeek = 'الأسبوع اللي قبل';
  static const heatmapNextWeek = 'الأسبوع اللي بعد';
  static const heatmapEmpty = 'ما في تسجيل';
  static const heatmapLegend = 'المفتاح: مربع فاضي = ما في تسجيل، وكل ما غمق كل ما كان اليوم أكمل';
}
