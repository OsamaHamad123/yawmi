import 'digits.dart';

/// Arabic strings for the roadmap feature.
abstract final class RoadmapStrings {
  static const title = 'الخطة';

  // Status chip (shared with the week screen).
  static const statusTodo = 'لسا';
  static const statusDoing = 'شغّال';
  static const statusDone = 'خلص';
  static const tapToChange = 'اضغط لتغيّر الحالة';

  // Item card
  static const how = 'كيف بالضبط';
  static const doneCriteria = 'علامة الإنجاز';
  static const extra = 'الوقت';

  // Area detail
  static const weeksSection = 'الأسابيع ١–١٣';
  static const monthsSection = 'الشهور ٤–١٢';
  static const milestonesSection = 'المحطات';
  static const currentPeriod = 'هلأ';
  static String month(int n) => 'الشهر ${arNum(n)}';
  static String percent(double ratio) => '${arNum((ratio * 100).round())}٪';
  static String doneOf(int done, int total) => '${arNum(done)} من ${arNum(total)}';
  static const emptyPlan = 'الخطة لسا ما نزلت، اسحب لتحدّث';
  static const emptyArea = 'ما في بنود لهالمجال لسا';
  static const areaNotFound = 'ما لقينا هالمجال';
}
