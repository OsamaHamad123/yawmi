import 'digits.dart';
import 'week_strings.dart';

/// Arabic strings for the roadmap feature.
abstract final class RoadmapStrings {
  static const title = 'الخطة';

  // Status pill (shared with the week screen). "ماشي" describes the state
  // better than "شغّال" (UX §1.3).
  static const statusTodo = 'لسا';
  static const statusDoing = 'ماشي';
  static const statusDone = 'خلص';
  static const tapToChange = 'اضغط لتغيّر الحالة';
  static String statusA11y(String status) => 'الحالة: $status';

  // Item details
  static const how = 'كيف بالضبط';
  static const doneCriteria = 'علامة الإنجاز';
  static const extra = 'الوقت';
  static const showDetails = 'التفاصيل';

  // Areas list
  static const activeAreas = 'المجالات الفعّالة';
  static String laterAreas(int n) => 'بتبدأ بعدين (${arNum(n)})';
  static String phaseStartsAt(int phase, int week) =>
      'المرحلة ${arNum(phase)} · من الأسبوع ${arNum(week)}';
  static String thisWeekItems(int n) => '${ArCount.items(n)} هالأسبوع';
  static String thisWeekDone(int done, int total) => '${WeekStrings.doneOf(done, total)} هالأسبوع';
  static const nothingThisWeek = 'ما في بنود هالأسبوع';
  static String planTotal(int done, int total) =>
      done == 0 ? '${ArCount.items(total)} بالخطة' : '${WeekStrings.doneOf(done, total)} خلصوا';
  static const fullPlan = 'الخطة كاملة';

  // Area detail
  static const tabWeeks = 'الأسابيع';
  static const tabMonths = 'الشهور';
  static const tabMilestones = 'المحطات';
  static const currentPeriod = 'إنت هون';
  static String month(int n) => 'الشهر ${arNum(n)}';
  static String inactiveBanner(int phase, int week) =>
      'بيبلّش بالمرحلة ${arNum(phase)} (الأسبوع ${arNum(week)}). القائمة للقراءة هلأ.';
  static String percent(double ratio) => '${arNum((ratio * 100).round())}٪';
  static String doneOf(int done, int total) => WeekStrings.doneOf(done, total);
  static const emptyPlan = 'الخطة لسا ما نزلت، اسحب لتحدّث';
  static const emptyArea = 'ما في بنود لهالمجال لسا';
  static const emptySection = 'ما في شي بهالقسم';
  static const areaNotFound = 'ما لقينا هالمجال';
}
