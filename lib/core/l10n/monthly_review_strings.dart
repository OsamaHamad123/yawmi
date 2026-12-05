import 'digits.dart';
import 'week_strings.dart';

/// Arabic strings for the monthly review (I4).
abstract final class MonthlyReviewStrings {
  static const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// "ديسمبر".
  static String monthName(DateTime m) => months[m.month - 1];

  /// "ديسمبر ٢٠٢٦".
  static String monthYear(DateTime m) => '${monthName(m)} ${arNum(m.year)}';

  static const entry = 'المراجعة الشهرية';
  static const entryHint = 'قيّم كل مجال وشوف أرقام الشهر';
  static String entryDone(DateTime m) => 'راجعت ${monthName(m)} ✓';
  static String dueTitle(DateTime m) => 'آخر جمعة بالشهر: وقت مراجعة ${monthName(m)}';
  static const dueBody = '٥ دقايق: قيّم المجالات، وشو نجح، وتعديل واحد للشهر الجاي.';
  static const start = 'ابدأ المراجعة';

  static String title(DateTime m) => 'مراجعة ${monthName(m)}';
  static const monthPicker = 'الشهر';
  static const archive = 'المراجعات اللي فاتت';
  static const noArchive = 'لسا ما في مراجعات شهرية. أول وحدة آخر جمعة بالشهر.';

  // Numbers
  static const numbers = 'أرقام الشهر';
  static const numbersEmpty = 'لسا ما في تسجيلات بهالشهر';
  static String daysCounted(int n) => 'محسوبة على ${ArCount.days(n)}';
  static const rowPrayers = 'الصلاة';
  static String prayers(int onTime, int possible) =>
      '${WeekStrings.doneOf(onTime, possible)} بوقتها';
  static const rowFajr = 'الفجر';
  static String fajr(int days, int of) => '${WeekStrings.doneOf(days, of)} يوم';
  static const rowQuran = 'القرآن';
  static String quran(int pages, int days) => '${ArCount.pages(pages)} · ${ArCount.days(days)}';
  static const rowGym = 'الجيم';
  static String gym(int done, int target) =>
      target > 0 ? '${WeekStrings.doneOf(done, target)} حصة' : ArCount.sessions(done);
  static const rowSleep = 'النوم بالهدف';
  static String sleep(int ok, int nights) =>
      nights == 0 ? 'ما سجّلت نوم' : '${WeekStrings.doneOf(ok, nights)} ليلة';
  static const rowMoneyDays = 'أيام تسجيل الفلوس';
  static String moneyDays(int days, int of) => WeekStrings.doneOf(days, of);
  static const rowSpend = 'الصرف الشخصي';
  static const rowWins = 'الانتصارات';
  static const _wins = ArCount(
    one: 'انتصار واحد',
    two: 'انتصارين',
    few: 'انتصارات',
    many: 'انتصار',
  );
  static String wins(int n) => n == 0 ? 'لسا ما كتبت' : _wins(n);

  // Ratings + text
  static const ratingsTitle = 'قيّم كل مجال من ١ لـ ١٠';
  static const ratingsNote = 'على قد ما حسّيت إنك ماشي فيه هالشهر. مش امتحان.';
  static String ratingLabel(String area, int v) => '$area: ${arNum(v)} من ١٠';
  static const best = 'أهم حاجة نجحت';
  static const bestHint = 'شو أكتر شي مشي منيح هالشهر؟';
  static const oneChange = 'تعديل واحد';
  static const oneChangeHint = 'شي واحد بس بتغيّره الشهر الجاي';
  static const save = 'احفظ المراجعة';
  static const update = 'حدّث المراجعة';
  static const saved = 'انحفظت المراجعة';

  // Archive rows
  static String average(double v) => 'المعدّل ${arNum(v.toStringAsFixed(1))}';
  static String archiveRating(String area, int v) => '$area ${arNum(v)}';
}
