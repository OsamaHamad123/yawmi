import 'digits.dart';

/// Arabic strings for the week feature.
abstract final class WeekStrings {
  static const title = 'هالأسبوع';

  static String header(int week, int phase) => 'الأسبوع ${arNum(week)} · المرحلة ${arNum(phase)}';
  static String monthNote(int month) => 'خطة الشهر ${arNum(month)}';
  static String doneOf(int done, int total) => '${arNum(done)}/${arNum(total)} تم';

  static const _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// "البرنامج بيبلّش الأحد ٦ ديسمبر" built from the real program start.
  static String startsOn(DateTime d) =>
      'البرنامج بيبلّش ${_weekdays[d.weekday - 1]} ${arabicDigits(d.day)} ${_months[d.month - 1]}، '
      'هاد معاينة للأسبوع الأول';

  static String arabicDigits(int n) => arNum(n);

  // Review card
  static const reviewTitle = 'مراجعة Claude للأسبوع';
  static const reviewSummary = 'الملخص';
  static const reviewWins = 'الإنجازات';
  static const reviewNextFocus = 'التركيز الجاي';

  // Items
  static const noItems = 'ما في بنود لهالأسبوع لسا. اسحب لتحدّث';

  // Free tasks
  static const tasksTitle = 'مهام إضافية';
  static const noTasks = 'ما في مهام إضافية';
  static const addTask = 'ضيف مهمة';
  static const taskHint = 'شو المهمة؟';
  static const areaOptional = 'المجال (اختياري)';
  static const noArea = 'بدون مجال';
  static const fromClaude = 'من Claude';
  static const taskDeleted = 'انحذفت المهمة';
  static const deleteTaskQ = 'تحذف هالمهمة؟';
}
